{{/*
Expand the name of the chart.
*/}}
{{- define "groundcover.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "groundcover.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "groundcover.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "groundcover.labels.partOf" -}}
{{- if .Values.global.groundcoverPartOf -}}
{{- .Values.global.groundcoverPartOf -}}
{{- else -}}
groundcover
{{- end -}}
{{- end }}

{{- define "groundcover.labels" -}}
app.kubernetes.io/part-of: '{{ include "groundcover.labels.partOf" . }}'
{{ with .Values.global.groundcoverLabels }}
{{- toYaml . }}
{{- end }}
{{- end }}

{{/*
Default frontend domain used by backend services when rendering app links.
*/}}
{{- define "groundcover.frontendDomain" -}}
{{- $globalFrontendDomain := .Values.global.frontendDomain | default "" -}}
{{- $routerFrontendDomain := .Values.router.frontendDomain | default "" -}}
{{- if and $routerFrontendDomain (eq $globalFrontendDomain "app.groundcover.com") -}}
{{- $routerFrontendDomain -}}
{{- else -}}
{{- $globalFrontendDomain | default $routerFrontendDomain | default "app.groundcover.com" -}}
{{- end -}}
{{- end }}

{{- define "groundcover.frontendUrl" -}}
{{- printf "https://%s" (include "groundcover.frontendDomain" .) -}}
{{- end }}

{{/*
Validate and render a container resizePolicy block.
*/}}
{{- define "groundcover.containerResizePolicy" -}}
{{- $value := .value -}}
{{- $path := .path -}}
{{- $indent := .indent | int -}}
{{- $kubeVersion := .kubeVersion -}}
{{- if $value -}}
{{- if not (kindIs "slice" $value) -}}
{{- fail (printf "%s must be a list of objects with resourceName and restartPolicy" $path) -}}
{{- end -}}
{{- range $index, $policy := $value -}}
{{- $entryPath := printf "%s[%d]" $path $index -}}
{{- if not (kindIs "map" $policy) -}}
{{- fail (printf "%s must be an object with resourceName and restartPolicy" $entryPath) -}}
{{- end -}}
{{- if not (hasKey $policy "resourceName") -}}
{{- fail (printf "%s.resourceName is required" $entryPath) -}}
{{- end -}}
{{- if not (hasKey $policy "restartPolicy") -}}
{{- fail (printf "%s.restartPolicy is required" $entryPath) -}}
{{- end -}}
{{- $resourceName := get $policy "resourceName" -}}
{{- $restartPolicy := get $policy "restartPolicy" -}}
{{- if or (not (kindIs "string" $resourceName)) (empty $resourceName) -}}
{{- fail (printf "%s.resourceName must be a non-empty string" $entryPath) -}}
{{- end -}}
{{- if or (not (kindIs "string" $restartPolicy)) (not (has $restartPolicy (list "NotRequired" "RestartContainer"))) -}}
{{- fail (printf "%s.restartPolicy must be one of NotRequired or RestartContainer" $entryPath) -}}
{{- end -}}
{{- end -}}
{{- if semverCompare ">=1.27.0-0" $kubeVersion -}}
{{- printf "resizePolicy:" | nindent $indent -}}
{{- toYaml $value | nindent (add $indent 2 | int) -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Render a non-negative integer as a quoted decimal string. Quoting preserves
int64 precision through Helm/YAML, while the decimal-only check rejects values
that YAML has already converted to a fractional or scientific-notation float.
*/}}
{{- define "groundcover.nonNegativeInteger" -}}
{{- $value := .value -}}
{{- $rendered := toString $value -}}
{{- if kindIs "float64" $value -}}
{{- if or (lt $value 0.0) (ne $value (floor $value)) (gt $value (float64 "9007199254740991")) -}}
{{- fail (printf "%s must be a non-negative integer written in decimal form, got %q" .path $rendered) -}}
{{- end -}}
{{- $rendered = printf "%.0f" $value -}}
{{- end -}}
{{- if not (regexMatch "^(0|[1-9][0-9]*)$" $rendered) -}}
{{- fail (printf "%s must be a non-negative integer written in decimal form, got %q" .path $rendered) -}}
{{- end -}}
{{- if or (gt (len $rendered) 19) (and (eq (len $rendered) 19) (gt $rendered "9223372036854775807")) -}}
{{- fail (printf "%s must not exceed 9223372036854775807, got %q" .path $rendered) -}}
{{- end -}}
{{- $rendered | quote -}}
{{- end -}}

{{- define "groundcover.profileSamplePercent" -}}
{{- if not (or (kindIs "float64" .) (kindIs "int" .) (kindIs "int64" .)) -}}
{{- fail "minSamplePercent must be a finite percentage between 0 and 100" -}}
{{- end -}}
{{- $percent := float64 . -}}
{{- if or (ne $percent $percent) (lt $percent 0.0) (gt $percent 100.0) -}}
{{- fail "minSamplePercent must be a finite percentage between 0 and 100" -}}
{{- end -}}
{{- $percent -}}
{{- end -}}

{{/*
Selector labels
*/}}
{{- define "groundcover.selectorLabels" -}}
app.kubernetes.io/name: {{ include "groundcover.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "groundcover.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "groundcover.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}


{{- define "groundcover.config.secretName" -}}
{{- print "groundcover-config" -}}
{{- end -}}


{{/*
Get cluster_id from values or generate random one
*/}}
{{- define "groundcover.clusterId" -}}
{{- $secret := (lookup "v1" "Secret" .Release.Namespace (include "groundcover.config.secretName" .) | default dict) -}}
{{- if .Values.clusterId -}}
    {{- .Values.clusterId -}}
{{- else if $secret -}}
    {{- index $secret "data" "GC_CLUSTER_ID" | b64dec -}}
{{- else -}}
    {{- fail "A valid .Values.clusterId is required!" -}}
{{- end -}}
{{- end -}}

{{- define "groundcover.region" -}}
{{- .Values.region | default "undefined" }}
{{- end }}

{{- define "groundcover.env" -}}
{{- .Values.env | default "" }}
{{- end }}


{{- define "groundcover.shouldDropRunningNamespaces" -}}
{{ if not (quote .Values.shouldDropRunningNamespaces | empty)  }}
{{- .Values.shouldDropRunningNamespaces -}}
{{- else if .Values.global.airgap -}}
{{- printf "false"  -}}
{{- else if not .Values.global.backend.enabled -}}
{{- printf "false"  -}}
{{- else -}}
{{- printf "true" }}
{{- end }}
{{- end }}


{{- define "groundcover.dropRunningNamespaceLogs" -}}
{{ if not (quote .Values.dropRunningNamespaceLogs | empty)  }}
{{- .Values.dropRunningNamespaceLogs -}}
{{- else if .Values.global.airgap -}}
{{- printf "false"  -}}
{{- else if not .Values.global.backend.enabled -}}
{{- printf "false"  -}}
{{- else -}}
{{- printf "true" }}
{{- end }}
{{- end }}


{{- define "agent.monitoring.port" -}}
{{- default 9102 (.Values.agent.monitoring).port -}}
{{- end -}}

{{- define "groundcover.predefinedApikeySecretName" -}}
{{- default "api-key" .Values.global.groundcoverPredefinedTokenSecret.secretName -}}
{{- end -}}

{{- define "groundcover.apikeySecretName" -}}
{{- $preferred := .Values.global.groundcoverPreferredTokenSecretName -}}
{{- $secret := dict -}}
{{- if $preferred -}}
{{- $secret = lookup "v1" "Secret" .Release.Namespace $preferred | default dict -}}
{{- end -}}
{{- if hasKey ($secret.data | default dict) (include "groundcover.apikeySecretKey" .) -}}
{{- $preferred -}}
{{- else -}}
{{- include "groundcover.predefinedApikeySecretName" . -}}
{{- end -}}
{{- end -}}

{{- define "groundcover.apikeySecretKey" -}}
{{- default "API_KEY" .Values.global.groundcoverPredefinedTokenSecret.secretKey -}}
{{- end -}}

{{- define "imagePullSecrets" }}
{{- default .Values.global.imagePullSecrets .Values.imagePullSecrets | toJson -}}
{{- end -}}}}

{{- define "incloud.otel.http.url" -}}
{{- printf "https://api-otel-http.%s" .Values.global.ingress.site -}}
{{- end -}}

{{- define "incloud.metrics.http.url" -}}
{{- printf "https://metrics-http.%s" .Values.global.ingress.site -}}
{{- end -}}

{{- define "incloud.otel.grpc.url" -}}
{{- printf "api-otel-grpc.%s:443" .Values.global.ingress.site -}}
{{- end -}}

{{- define "incloud.ingestion.http.url" -}}
{{- printf "https://%s" .Values.global.ingress.site -}}
{{- end -}}

{{- define "incloud.ingestion.json.url" -}}
{{- printf "https://%s/ingest/v2/json" .Values.global.ingress.site -}}
{{- end -}}

{{- define "incloud.ingestion.otlp.health.url" -}}
{{-  printf "%s/ingest/v2/health" (include "incloud.ingestion.http.url" .) -}}
{{- end -}}

{{- define "incloud.ingestion.otlp.http.logs.url" -}}
{{-  printf "%s/ingest/v2/otlp/logs" (include "incloud.ingestion.http.url" .) -}}
{{- end -}}

{{- define "incloud.ingestion.otlp.http.traces-as-logs.url" -}}
{{-  printf "%s/ingest/v2/otlp/traces-as-logs" (include "incloud.ingestion.http.url" .) -}}
{{- end -}}

{{- define "incloud.ingestion.otlp.http.custom.url" -}}
{{-  printf "%s/ingest/v2/otlp/custom" (include "incloud.ingestion.http.url" .) -}}
{{- end -}}

{{- define "telemetry.enabled" }}
{{- if .Values.metrics -}}
    {{- .Values.metrics.enabled -}}
{{- else -}}
    {{- .Values.global.telemetry.enabled -}}
{{- end -}}
{{- end -}}

{{- define "victoria-metrics-agent.fullname" -}}
{{- printf "%s-victoria-metrics-agent" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "telemetry.metrics.url" }}
{{- if and .Values.metrics .Values.metrics.host -}}
    {{- printf "https://%s/api/v1/write" .Values.metrics.host -}}
{{- else -}}
    {{- .Values.global.telemetry.metrics.url -}}
{{- end -}}
{{- end -}}

{{- define "sensor.telemetry.metrics.prometheusUrl" -}}
{{- $scheme := .scheme | default "https" -}}
{{- printf "%s://%s/api/v1/import/prometheus" $scheme .host -}}
{{- end -}}

{{- define "sensor.telemetry.metrics.url" }}
{{- if and .Values.metrics .Values.metrics.host -}}
    {{- include "sensor.telemetry.metrics.prometheusUrl" (dict "host" .Values.metrics.host "scheme" "https") -}}
{{- else if .Values.isk8s -}}
    {{- include "sensor.telemetry.metrics.prometheusUrl" (dict "host" (printf "%s:8429" (include "victoria-metrics-agent.fullname" .)) "scheme" "http") -}}
{{- else -}}
    {{- .Values.global.telemetry.metrics.url -}}
{{- end -}}
{{- end -}}

{{- define "telemetry.metrics.interval" }}
{{- if .Values.metrics -}}
    {{- .Values.metrics.interval -}}
{{- else -}}
    {{- .Values.global.telemetry.metrics.interval -}}
{{- end -}}
{{- end -}}

{{- define "telemetry.metrics.base.url" }}
{{- $url := urlParse (include "telemetry.metrics.url" .) -}}
{{- printf "%s://%s" (get $url "scheme") (get $url "host") -}}
{{- end -}}

{{- define "telemetry.logs.url" }}
{{- if and .Values.logging .Values.logging.host -}}
    {{- printf "https://%s/v1/logs" .Values.logging.host -}}
{{- else -}}
    {{- .Values.global.telemetry.logs.url -}}
{{- end -}}
{{- end -}}

{{- define "telemetry.traces.otlpUrl" }}
    {{- .Values.global.telemetry.traces.otlpUrl -}}
{{- end -}}

{{- define "telemetry.traces.zipkinUrl" }}
    {{- .Values.global.telemetry.traces.zipkinUrl -}}
{{- end -}}

{{- define "db-manager.ready.http.url" -}}
{{- print "http://db-manager:8888/writer-ready" -}}
{{- end -}}

{{- define "db-manager.http.url" -}}
{{- print "http://db-manager:8888" -}}
{{- end -}}

{{/*
Minimum ClickHouse major.minor db-manager waits for on every shard before migrating.
Empty disables the check.
*/}}
{{- define "db-manager.minClickhouseVersion" -}}
{{- .Values.dbManager.minClickhouseVersion | default "" -}}
{{- end -}}

{{- define "fleet-manager.url" -}}
{{- if .Values.fleetClientConfig.overrideURL -}}
    {{- .Values.fleetClientConfig.overrideURL -}}
{{- else if not .Values.global.backend.enabled -}}
    {{- printf "https://%s/fleet-manager/api/client/v2/config" .Values.global.ingress.site -}}
{{- else -}}
    {{- printf "http://%s:8080/api/client/v2/config" (include "fleet-manager.fullname" .) -}}
{{- end -}}
{{- end -}}

{{- define "fleet-manager.cluster-info.url" -}}
{{- printf "%s/api/client/v1/cluster-info" (include "fleet-manager.url" . | trimSuffix "/api/client/v2/config") -}}
{{- end -}}

{{- define "fleet-manager.commands.url" -}}
{{- printf "%s/api/client/v1/commands" (include "fleet-manager.base.url" .) -}}
{{- end -}}

{{- define "fleet-manager.base.url" -}}
{{- if .Values.fleetClientConfig.overrideBaseURL -}}
    {{- .Values.fleetClientConfig.overrideBaseURL -}}
{{- else if not .Values.global.backend.enabled -}}
    {{- printf "https://%s/fleet-manager" .Values.global.ingress.site -}}
{{- else -}}
    {{- printf "http://%s:8080" (include "fleet-manager.fullname" .) -}}
{{- end -}}
{{- end -}}

{{- define "ingestion.traces.otlp.http.url" -}}
{{- if (include  "vector.useLocalVector" .) -}}
    {{ include "vector.tracesAsLogs.otlp.http.url" . }}
{{- else if .Values.global.ingress.site -}}
    {{ include "incloud.ingestion.otlp.http.traces-as-logs.url" . }}
{{- else -}}
    {{- fail "must use local vector or ingestion site" -}}
{{- end -}}
{{- end -}}

{{- define "ingestion.logs.otlp.http.url" -}}
{{- if (include  "vector.useLocalVector" .) -}}
    {{ include "vector.logs.otlp.http.url" . }}
{{- else if .Values.global.ingress.site -}}
    {{ include "incloud.ingestion.otlp.http.logs.url" . }}
{{- else -}}
    {{- fail "must use local vector or ingestion site" -}}
{{- end -}}
{{- end -}}

{{- define "ingestion.custom.otlp.http.url" -}}
{{- if (include  "vector.useLocalVector" .) -}}
    {{ include "vector.custom.otlp.http.url" . }}
{{- else if .Values.global.ingress.site -}}
    {{ include "incloud.ingestion.otlp.http.custom.url" . }}
{{- else -}}
    {{- fail "must use local vector or ingestion site" -}}
{{- end -}}
{{- end -}}

{{- define "ingestion.profiles.otlp.http.url" -}}
{{- $storage := .Values.vector.objectStorage -}}
{{- $localStorage := and $storage.allowed (or $storage.s3Bucket $storage.gcsBucket (and $storage.azureBlobContainer $storage.azureConnectionString)) -}}
{{- if and (not .Values.global.backend.enabled) .Values.global.ingress.site (not $localStorage) (not .Values.global.vector.custom.otlp.overrideHttpURL) -}}
    {{- include "incloud.ingestion.otlp.http.custom.url" . -}}
{{- else -}}
    {{- include "ingestion.custom.otlp.http.url" . -}}
{{- end -}}
{{- end -}}

{{- define "ingestion.health.http.url" -}}
{{- if (include  "vector.useLocalVector" .) -}}
    {{ include "vector.health.http.url" . }}
{{- else if .Values.global.ingress.site -}}
    {{ include "incloud.ingestion.otlp.health.url" . }}
{{- else -}}
    {{- fail "must use local vector or ingestion site" -}}
{{- end -}}
{{- end -}}

/* monitors ignore ingress config, always send to local  */
{{- define "ingestion.monitors.otlp.http.url" -}}
{{ include "vector.cluster.otlp.http.monitors.url" . }}
{{- end -}}

{{/*
  Helper for spreading helm love.

  Examples:
  {{- include "groundcover.debug.dump" (list "a" 1 "x" (dict "x1" nil)) }}
  {{- include "groundcover.debug.dump" $ }}
  {{- include "groundcover.debug.dump" . }}

  & co..
*/}}
{{- define "groundcover.debug.dump" -}}
{{- . | mustToPrettyJson | printf "\n\n%s" | fail }}
{{- end -}}

{{/*
Create the name of the agent priority class to use
*/}}
{{- define "groundcover.agentPriorityClass" -}}
{{- if .Values.agent.priorityClass.fullname }}
{{- .Values.agent.priorityClass.fullname }}
{{- else }}
{{- include "groundcover.fullname" . }}-sensor-high-priority
{{- end }}
{{- end }}

{{- define "incloud-ingress.certificate.name" -}}
{{ printf "%s-%s" .Release.Name .Values.global.ingress.certs.certificate.name }}
{{- end }}

{{- define "incloud-ingress.certificate.dnsNames" -}}
{{- range (append .Values.global.ingress.extraSites .Values.global.ingress.site) }}
- {{ . }}
- {{ printf "status.%s" . }}
- {{ printf "metrics-http.%s" . }}
- {{ printf "api-otel-http.%s" . }}
- {{ printf "api-otel-grpc.%s" . }}
{{- end }}
{{- end -}}

{{- define "incloud-ingress.customCertificate.name" -}}
{{ printf "%s-%s" .Release.Name .Values.global.ingress.certs.customCertificate.name }}
{{- end }}

{{- define "incloud-ingress.customCertificate.dnsNames" -}}
{{- if not (empty .Values.global.ingress.customDomains) }}
{{- range .Values.global.ingress.customDomains }}
- {{ . }}
{{- end }}
{{- end }}
{{- end -}}

{{/*
  keep.base.url: if portal.workflowsUrl is set (e.g. standalone.yaml), use it.
  Otherwise chart default (existing behavior): local keep when backend enabled.
*/}}
{{- define "keep.base.url" -}}
{{- $portal := index .Values "portal" -}}
{{- if and $portal $portal.workflowsUrl -}}
{{- $portal.workflowsUrl -}}
{{- else -}}
{{- printf "http://%s:8080" (include "keep.backend.fullname" .) -}}
{{- end -}}
{{- end -}}

{{- define "groundcover.fleetClientConfig" -}}
enabled: {{ .Values.global.fleetmanager.enabled }}
url: {{ include "fleet-manager.url" . }}
commandsURL: {{ include "fleet-manager.commands.url" . }}
insecureSkipVerify: {{ .Values.fleetClientConfig.insecureSkipVerify }}
tlsCertFile: {{ .Values.fleetClientConfig.tlsCertFile | default "" | quote }}
tlsKeyFile: {{ .Values.fleetClientConfig.tlsKeyFile | default "" | quote }}
tlsCAFile: {{ .Values.fleetClientConfig.tlsCAFile | default "" | quote }}
e2eDesiredStateFile: {{ .Values.fleetClientConfig.e2eDesiredStateFile | default "" | quote }}
{{- end }}

{{- define "groundcover.autonomousInfrastructure.watcherRules" -}}
- apiGroups:
  - ""
  resources:
  - pods
  - pods/resize
  verbs:
  - patch
- apiGroups:
  - apps
  resources:
  - deployments
  verbs:
  - patch
- apiGroups:
  - autoscaling
  resources:
  - horizontalpodautoscalers
  verbs:
  - get
  - list
  - watch
  - update
- apiGroups:
  - keda.sh
  resources:
  - scaledobjects
  verbs:
  - get
  - list
  - watch
  - update
- apiGroups:
  - argoproj.io
  resources:
  - rollouts
  verbs:
  - get
  - patch
{{- end }}

{{- define "groundcover.autonomousInfrastructure.enabled" -}}
{{- if not (kindIs "bool" .Values.global.autonomousInfrastructure.enabled) }}
{{- fail "global.autonomousInfrastructure.enabled must be an unquoted boolean" }}
{{- end }}
{{- if and .Values.global.agent.enabled .Values.global.autonomousInfrastructure.enabled }}true{{ end }}
{{- end }}

{{- define "groundcover.autonomousInfrastructure.mutatorName" -}}
autoinfra-mutator
{{- end }}

{{- define "groundcover.autonomousInfrastructure.mutatorSecretName" -}}
autoinfra-mutator-webhook-cert
{{- end }}

{{- define "groundcover.autonomousInfrastructure.webhookConfigurationName" -}}
{{- printf "z-%s-autoinfra" (include "groundcover.fullname" .) | trunc 253 | trimSuffix "-" }}
{{- end }}

{{- define "groundcover.autonomousInfrastructure.mutatorServicePort" -}}
8443
{{- end }}

{{- define "groundcover.autonomousInfrastructure.mutatorSelectorLabels" -}}
app: autoinfra-mutator
app.kubernetes.io/name: autoinfra-mutator
{{- end }}

{{- define "groundcover.watchWithGlobalNameFrom" -}}
{{- $watch := deepCopy (default (dict) .watch) -}}
{{- $global := default (dict) .global -}}
{{- range $kind := list "deployment" "statefulset" "daemonset" "job" "cronjob" "pod" -}}
{{- with get $global $kind -}}
{{- $_ := mergeOverwrite $watch (dict $kind (dict "workload" (dict "nameFrom" .))) -}}
{{- end -}}
{{- end -}}
{{- mergeOverwrite $watch (pick $global "crd") | toYaml -}}
{{- end }}

{{- define "groundcover.localBilling.enabled" -}}
{{- if or .Values.global.airgap .Values.global.local_billing -}}true{{- else -}}false{{- end -}}
{{- end -}}
