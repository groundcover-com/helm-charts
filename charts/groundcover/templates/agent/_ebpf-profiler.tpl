{{- define "groundcover.ebpfProfiler.enabled" -}}
{{- $root := .root -}}
{{- $sensorValues := .sensorValues -}}
{{- $profiler := dig "receivers" "profiles" "ebpfProfiler" (dict) $sensorValues -}}
{{- $enabled := dig "enabled" true $profiler -}}
{{- if not (kindIs "bool" $enabled) -}}
  {{- fail "agent.sensor.receivers.profiles.ebpfProfiler.enabled must be a boolean" -}}
{{- end -}}
{{- $sensorWithoutEBPF := not (dig "ebpfEnabled" true $sensorValues) -}}
{{- $ebpfEnabledFromRef := false -}}
{{- $ebpfModeFromRef := false -}}
{{- $ebpfMode := include "groundcover.sensor.ebpfMode" . -}}
{{- range $sensorValues.env -}}
  {{- if eq (toString .name) "FLORA_EBPFENABLED" -}}
    {{- $ebpfEnabledFromRef = hasKey . "valueFrom" -}}
    {{- if not $ebpfEnabledFromRef -}}
      {{- $sensorWithoutEBPF = has (tpl (toString .value) $root) (list "false" "False" "FALSE" "f" "F" "0") -}}
    {{- end -}}
  {{- end -}}
  {{- if eq (toString .name) "FLORA_EBPFMODE" -}}
    {{- $ebpfModeFromRef = hasKey . "valueFrom" -}}
    {{- if not $ebpfModeFromRef -}}
      {{- $ebpfMode = lower (trim (tpl (toString (get . "value")) $root)) -}}
      {{- if not (has $ebpfMode (list "" "enabled" "disabled" "auto")) -}}
        {{- fail "FLORA_EBPFMODE in agent.sensor.env must be one of: empty, enabled, disabled, auto" -}}
      {{- end -}}
    {{- end -}}
  {{- end -}}
{{- end -}}
{{- if ne $ebpfMode "" -}}
  {{- $sensorWithoutEBPF = eq $ebpfMode "disabled" -}}
{{- end -}}
{{- if and $enabled (not $root.Values.agent.gke.autopilot.enabled) (not $sensorWithoutEBPF) -}}
  {{- $unavailable := "" -}}
  {{- if $ebpfEnabledFromRef -}}
    {{- $unavailable = "enabled requires FLORA_EBPFENABLED in agent.sensor.env to be a value, not valueFrom" -}}
  {{- else if $ebpfModeFromRef -}}
    {{- $unavailable = "enabled requires FLORA_EBPFMODE in agent.sensor.env to be a value, not valueFrom" -}}
  {{- else if ne (toString $sensorValues.collectionEnabled) "true" -}}
    {{- $unavailable = "enabled requires agent.sensor.collectionEnabled=true" -}}
  {{- else if ne (toString $sensorValues.ingestionEnabled) "true" -}}
    {{- $unavailable = "enabled requires agent.sensor.ingestionEnabled=true" -}}
  {{- else if ne (toString (dig "apmIngestor" "otel" "direct" "enabled" false $sensorValues)) "true" -}}
    {{- $unavailable = "enabled requires agent.sensor.apmIngestor.otel.direct.enabled=true" -}}
  {{- else if ne (toString (dig "apmIngestor" "otel" "direct" "otlp" "enabled" false $sensorValues)) "true" -}}
    {{- $unavailable = "enabled requires agent.sensor.apmIngestor.otel.direct.otlp.enabled=true" -}}
  {{- else if le (dig "apmIngestor" "otel" "direct" "otlp" "grpcPort" 0 $sensorValues | int) 0 -}}
    {{- $unavailable = "enabled requires agent.sensor.apmIngestor.otel.direct.otlp.grpcPort to be greater than zero" -}}
  {{- else if ne (toString (dig "receivers" "profiles" "enabled" false $sensorValues)) "true" -}}
    {{- $unavailable = "enabled requires agent.sensor.receivers.profiles.enabled=true" -}}
  {{- else if ne (toString $root.Values.global.fleetmanager.enabled) "true" -}}
    {{- $unavailable = "enabled requires global.fleetmanager.enabled=true" -}}
  {{- end -}}
  {{- if not $unavailable -}}
true
  {{- else if hasKey $profiler "enabled" -}}
    {{- fail (printf "agent.sensor.receivers.profiles.ebpfProfiler.%s" $unavailable) -}}
  {{- end -}}
{{- end -}}
{{- end -}}

{{- define "groundcover.ebpfProfiler.anyEnabled" -}}
{{- $any := false -}}
{{- range $profile := ($.Values.agent.extraSensorProfiles | default (list (dict "name" ""))) -}}
  {{- $out := dict -}}
  {{- include "sensor.profile.values" (dict "root" $ "profile" $profile "out" $out) -}}
  {{- if include "groundcover.ebpfProfiler.enabled" (dict "root" $ "sensorValues" $out.sensorValues) -}}
    {{- $any = true -}}
  {{- end -}}
{{- end -}}
{{- if $any -}}
true
{{- end -}}
{{- end -}}

{{- define "groundcover.ebpfProfiler.controlDir" -}}
/var/run/groundcover/ebpf-profiler
{{- end -}}

{{- define "groundcover.ebpfProfiler.controlSocket" -}}
{{ include "groundcover.ebpfProfiler.controlDir" . }}/control.sock
{{- end -}}

{{- define "groundcover.ebpfProfiler.controlMount" -}}
- name: ebpf-profiler-control
  mountPath: {{ include "groundcover.ebpfProfiler.controlDir" . }}
{{- end -}}

{{- define "groundcover.ebpfProfiler.memoryInterval" -}}
{{- $diagnostics := dig "receivers" "profiles" "ebpfProfiler" "memoryDiagnostics" (dict) .sensorValues -}}
{{- if not (kindIs "map" $diagnostics) -}}
  {{- fail "agent.sensor.receivers.profiles.ebpfProfiler.memoryDiagnostics must be a map" -}}
{{- end -}}
{{- $enabled := dig "enabled" false $diagnostics -}}
{{- if not (kindIs "bool" $enabled) -}}
  {{- fail "agent.sensor.receivers.profiles.ebpfProfiler.memoryDiagnostics.enabled must be a boolean" -}}
{{- end -}}
{{- if $enabled -}}
  {{- if ne (lower (toString (default false .root.Values.agent.hostNetwork))) "false" -}}
    {{- fail "agent.hostNetwork must be false for eBPF memory diagnostics to keep the heap endpoint on Pod loopback" -}}
  {{- end -}}
  {{- $epoch := toDate "2006-01-02" "2000-01-01" -}}
  {{- $nanos := ((dateModify (toString $diagnostics.interval) $epoch).Sub $epoch).Nanoseconds -}}
  {{- if or (lt $nanos 60000000000) (gt $nanos 86400000000000) -}}
    {{- fail "agent.sensor.receivers.profiles.ebpfProfiler.memoryDiagnostics.interval must be a duration from 1m to 24h" -}}
  {{- end -}}
  {{- $diagnostics.interval -}}
{{- end -}}
{{- end -}}

{{- define "groundcover.ebpfProfiler.container" -}}
{{- $root := .root -}}
{{- $sensorValues := .sensorValues -}}
{{- $profiler := dig "receivers" "profiles" "ebpfProfiler" (dict) $sensorValues -}}
{{- if include "groundcover.ebpfProfiler.enabled" . -}}
  {{- $grpcPort := dig "apmIngestor" "otel" "direct" "otlp" "grpcPort" 0 $sensorValues | int -}}
  {{- $samples := toString $profiler.samplesPerSecond -}}
  {{- if not (and (regexMatch "^[0-9]+$" $samples) (le 1 (atoi $samples)) (le (atoi $samples) 1000)) -}}
    {{- fail "agent.sensor.receivers.profiles.ebpfProfiler.samplesPerSecond must be a whole number from 1 to 1000" -}}
  {{- end -}}
  {{- $epoch := toDate "2006-01-02" "2000-01-01" -}}
  {{- $intervalNanos := ((dateModify (toString $profiler.reportInterval) $epoch).Sub $epoch).Nanoseconds -}}
  {{- if or (lt $intervalNanos 1000000000) (gt $intervalNanos 60000000000) -}}
    {{- fail "agent.sensor.receivers.profiles.ebpfProfiler.reportInterval must be a duration from 1s to 1m, such as 5s" -}}
  {{- end -}}
  {{- $minAge := dig "minProcessAge" "5s" $profiler | toString -}}
  {{- $validAge := regexMatch "^(0|([0-9]+(\\.[0-9]*)?(ns|us|µs|ms|s|m|h))+)$" $minAge -}}
  {{- if or (not $validAge) (gt ((mustDateModify $minAge $epoch).Sub $epoch).Nanoseconds 3600000000000) -}}
    {{- fail "agent.sensor.receivers.profiles.ebpfProfiler.minProcessAge must be a duration from 0s to 1h, such as 5s" -}}
  {{- end -}}
- name: ebpf-profiler
  image: {{ tpl $profiler.image.repository $root }}:{{ tpl $profiler.image.tag $root }}
  imagePullPolicy: {{ default "Always" $root.Values.agent.imagePullPolicy }}
  env:
    - name: GC_EBPF_PROFILER_SAMPLES_PER_SECOND
      value: {{ $profiler.samplesPerSecond | quote }}
    - name: GC_EBPF_PROFILER_REPORT_INTERVAL
      value: {{ $profiler.reportInterval | quote }}
    - name: GC_EBPF_PROFILER_MIN_PROCESS_AGE
      value: {{ $minAge | quote }}
    - name: GC_EBPF_PROFILER_OTLP_ENDPOINT
      value: {{ printf "127.0.0.1:%d" $grpcPort | quote }}
    - name: GC_EBPF_PROFILER_CONTROL_SOCKET
      value: {{ include "groundcover.ebpfProfiler.controlSocket" . | quote }}
    {{- with include "groundcover.ebpfProfiler.memoryInterval" . }}
    - name: GC_EBPF_PROFILER_MEMORY_INTERVAL
      value: {{ . | quote }}
    {{- end }}
  resources:
    {{- toYaml $profiler.resources | nindent 4 }}
  securityContext:
    privileged: true
  volumeMounts:
    - name: sys-kernel-debug
      mountPath: /sys/kernel/debug
    - name: sys-kernel-tracing
      mountPath: {{ include "groundcover.sensor.tracefs.mount.path" (dict "sensorValues" $sensorValues) }}
    {{- include "groundcover.ebpfProfiler.controlMount" . | nindent 4 }}
{{- end -}}
{{- end -}}
