{{- define "box.integer" -}}
{{- if and (kindIs "float64" .) (eq (floor .) .) -}}
{{- printf "%.0f" . -}}
{{- else -}}
{{- toString . -}}
{{- end -}}
{{- end -}}

{{- define "box.sizeBytes" -}}
{{- $size := include "box.integer" . -}}
{{- if not (regexMatch "^([0-9]+|[0-9]+([.][0-9]+)?([KMGTP]i|[kMGTP]))$" $size) -}}
{{- fail (printf "Box size %q must be a storage quantity such as 64Gi" $size) -}}
{{- end -}}
{{- $number := regexFind "^[0-9.]+" $size -}}
{{- $units := dict "" 1 "k" 1000 "M" 1000000 "G" 1000000000 "T" 1000000000000 "P" 1000000000000000 "Ki" 1024 "Mi" 1048576 "Gi" 1073741824 "Ti" 1099511627776 "Pi" 1125899906842624 -}}
{{- mulf (float64 $number) (get $units (trimPrefix $number $size)) | int64 -}}
{{- end -}}

{{- define "box.diskBudget" -}}
{{- $size := include "box.sizeBytes" .size | int64 -}}
{{- $limit := sub (div (mul $size 9) 10) 1073741824 -}}
{{- $budget := include "box.integer" (default "" .diskBudget) -}}
{{- if eq (toString .diskBudget) "0" -}}
{{- $budget = "0" -}}
{{- end -}}
{{- if not $budget -}}
{{- $budget = div (mul $size 8) 10 | toString -}}
{{- end -}}
{{- if or (not (regexMatch "^[1-9][0-9]{0,17}$" $budget)) (gt (int64 $budget) $limit) -}}
{{- fail (printf "Box diskBudget %s must be a positive whole number of bytes, at most %d for size %v (90%% of size minus 1 GiB)" $budget $limit .size) -}}
{{- end -}}
{{- $budget -}}
{{- end -}}

{{- define "box.name" -}}
{{- $config := .root.Values.global.box -}}
{{- $base := printf "box-%s-%s-nodes" .root.Release.Name .key -}}
{{- if eq .key "clickhouse" -}}
{{- $base = printf "box-%s-nodes" .root.Release.Name -}}
{{- end -}}
{{- if gt (len $base) 52 -}}
{{- $base = printf "%s-%s" ($base | trunc 43 | trimSuffix "-") ($base | sha256sum | trunc 8) -}}
{{- end -}}
{{- default $base (default $config.defaults.nameOverride (index $config.instances .key | default dict).nameOverride) -}}
{{- end -}}

{{- define "box.instance" -}}
{{- $config := .root.Values.global.box -}}
{{- $instance := index $config.instances .key -}}
{{- if not ($instance).enabled -}}
{{- fail (printf "global.box.instances.%s must be enabled" .key) -}}
{{- end -}}
{{- $box := mergeOverwrite (deepCopy $config.defaults) $instance -}}
{{- if and (ne $box.volumeAnnotations nil) (not (kindIs "map" $box.volumeAnnotations)) -}}
{{- fail "Box volumeAnnotations must be a map" -}}
{{- end -}}
{{- range $key, $value := $box.volumeAnnotations -}}
{{- if has (kindOf $value) (list "map" "slice" "invalid") -}}
{{- fail (printf "Box volumeAnnotations[%s] must be a string, number or boolean" $key) -}}
{{- end -}}
{{- $_ := set $box.volumeAnnotations $key (include "box.integer" $value) -}}
{{- end -}}
{{- $_ := set $box "diskBudget" (include "box.diskBudget" $box) -}}
{{- $_ := set $box "name" (include "box.name" .) -}}
{{- $repository := required "global.box.image.repository is required" (tpl $config.image.repository .root) -}}
{{- $tag := required "global.box.image.tag is required" (tpl $config.image.tag .root) -}}
{{- if not (has $config.metricsCollector (list "victoria-metrics-agent" "metrics-ingester")) -}}
{{- fail "global.box.metricsCollector must be victoria-metrics-agent or metrics-ingester" -}}
{{- end -}}
{{- $_ := set $box "metrics" (include "box.metricsEnabled" .root) -}}
{{- $_ := set $box "profiling" (include "box.profilingEnabled" .root) -}}
{{- $_ := set $box "image" (printf "%s:%s" $repository $tag) -}}
{{- toYaml $box -}}
{{- end -}}

{{- define "box.container" -}}
image: {{ .image | quote }}
{{- if or .metrics .profiling }}
ports:
  {{- if .metrics }}
  - name: box-metrics
    containerPort: 9102
  {{- end }}
  {{- if .profiling }}
  - name: box-pprof
    containerPort: 6060
  {{- end }}
{{- end }}
securityContext:
  runAsNonRoot: true
  runAsUser: 1001
  allowPrivilegeEscalation: false
  capabilities:
    drop: [ALL]
resources: {{- toYaml .resources | nindent 2 }}
{{- with .existingSecret }}
envFrom:
  - secretRef:
      name: {{ . | quote }}
{{- end }}
env:
  - name: GOMEMLIMIT
    value: {{ .goMemLimit | quote }}
{{- end }}

{{- define "box.args" -}}
- -pprof=false
{{- if .metrics }}
- -metrics-listen=:9102
{{- end }}
{{- if .profiling }}
- -pprof-listen=:6060
{{- end }}
- '-placement-pattern=^(?:.*/)?([^/]+)/[^/]+$'
- {{ printf "-bucket=%s" (required "Box bucket is required" .bucket) | quote }}
- {{ printf "-region=%s" (required "Box region is required" .region) | quote }}
- {{ printf "-prefix=%s" .prefix | quote }}
{{- with .endpoint }}
- {{ printf "-endpoint=%s" . | quote }}
{{- end }}
{{- end }}

{{- define "box.pod" -}}
{{- with .box.serviceAccountName }}
serviceAccountName: {{ . | quote }}
{{- end }}
imagePullSecrets: {{ include "imagePullSecrets" .root }}
{{- with .box.nodeSelector }}
nodeSelector: {{- toYaml . | nindent 2 }}
{{- end }}
{{- with .box.tolerations }}
tolerations: {{- toYaml . | nindent 2 }}
{{- end }}
securityContext:
  fsGroup: 1001
{{- end }}

{{- define "box.gateway" -}}
{{- with .box -}}
{{- include "box.container" (set (deepCopy .) "resources" .gatewayResources) }}
args:
  - gateway
  - -listen=127.0.0.1:19000
  - -gateway-id={{ $.id }}
  - -node-template=http://{{ .name }}-{i}.{{ .name }}:9100
  - -node-count={{ .nodeCount }}
  - -replication={{ .replication }}
  - -hold={{ .hold }}
  - -round={{ .round }}
  {{- include "box.args" . | nindent 2 }}
startupProbe:
  exec:
    command:
      - wget
      - -qO-
      - "http://127.0.0.1:19000/{{ .bucket }}/?list-type=2&prefix={{ .prefix }}&max-keys=1"
  periodSeconds: 5
  timeoutSeconds: 3
  failureThreshold: 60
{{- end }}
{{- end }}

{{- define "box.metricsEnabled" -}}
{{- if or .Values.global.telemetry.enabled (eq "metrics-ingester" ((.Values.global.box).metricsCollector | default "")) -}}true{{- end -}}
{{- end }}

{{- define "box.metricsIngress" -}}
- from:
    - podSelector:
        matchLabels:
          app.kubernetes.io/name: {{ .Values.global.box.metricsCollector }}
          app.kubernetes.io/instance: {{ .Release.Name }}
  ports:
    - port: 9102
{{- end }}

{{- define "box.profilingEnabled" -}}
{{- if eq (toString ((.Values.global.box).profiling).enabled) "true" -}}true{{- end -}}
{{- end }}

{{- define "box.profilingAnnotations" -}}
{{- range list "cpu" "goroutine" "memory" }}
profiles.groundcover.com/{{ . }}.port: "6060"
profiles.groundcover.com/{{ . }}.scrape: "true"
{{- end }}
{{- end }}

{{- define "box.profilingIngress" -}}
- from:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: {{ .Values.global.box.profiling.sensorNamespace | default .Release.Namespace | quote }}
      podSelector:
        matchLabels:
          app.kubernetes.io/name: sensor
  ports:
    - port: 6060
{{- end }}

{{- define "box.scrapedBy" -}}
{{- if and (include "box.metricsEnabled" .root) (eq .collector ((.root.Values.global.box).metricsCollector | default "")) -}}
{{- range (.root.Values.global.box).instances -}}
{{- if .enabled -}}true{{- break -}}{{- end -}}
{{- end -}}
{{- end -}}
{{- end }}

{{- define "box.scrapeJob" -}}
job_name: groundcover-box
scrape_interval: 30s
kubernetes_sd_configs:
  - role: pod
    namespaces:
      own_namespace: true
relabel_configs:
  - action: keep
    source_labels: [__meta_kubernetes_pod_container_name, __meta_kubernetes_pod_container_port_name]
    regex: 'box-(node|gateway);box-metrics'
  - source_labels: [__meta_kubernetes_pod_container_name]
    target_label: container
  - source_labels: [__meta_kubernetes_pod_name]
    target_label: instance
  - source_labels: [__meta_kubernetes_namespace]
    target_label: namespace
  - source_labels: [__meta_kubernetes_pod_name]
    target_label: pod
  - source_labels: [__meta_kubernetes_pod_controller_name]
    target_label: workload
  {{- range $label, $value := .Values.global.box.metricsLabels }}
  - target_label: {{ $label | quote }}
    replacement: {{ $value | quote }}
  {{- end }}
metric_relabel_configs:
  - action: keep
    source_labels: [__name__]
    regex: 'box_.+'
{{- end }}
