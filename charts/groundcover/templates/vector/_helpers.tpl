{{- define "vector.useLocalVector" -}}
{{ if .Values.global.vector.forceRemote }}{{ else if .Values.global.vector.forceLocal }}
true
{{ else if .Values.global.backend.enabled }}
true
{{ else if (and (not (empty .Values.vector.objectStorage.s3Bucket)) .Values.vector.objectStorage.allowed) }}
true
{{ else if (and (not (empty .Values.vector.objectStorage.gcsBucket)) .Values.vector.objectStorage.allowed) }}
true
{{ else if (and (not (empty .Values.vector.objectStorage.azureBlobContainer)) (not (empty .Values.vector.objectStorage.azureConnectionString)) .Values.vector.objectStorage.allowed) }}
true
{{ else if (or (.Values.vector.customComponents.sinks.overrideSinks) (.Values.vector.customComponents.transforms.overrideTransforms) (.Values.vector.customComponents.sources.overrideSources)) }}
true
{{ else if (or (.Values.vector.logsPipeline.extraSteps) (.Values.vector.tracesPipeline.extraSteps)) }}
true
{{ else if (.Values.vector.eventsPipelines) }}
true
{{ else if (or (.Values.vector.customComponents.transforms.extraTransforms) (.Values.vector.customComponents.sinks.extraSinks)) }}
true
{{- end -}}
{{- end -}}

{{- define "vector.s3.secretName" -}}
{{ print "vector-s3-secret" }}
{{- end -}}

{{- define "vector.s3.secretKey" -}}
{{- print "S3_ACCESS_KEY_SECRET" -}}
{{- end -}}

{{- define "vector.s3.accessKey" -}}
{{- print "S3_ACCESS_KEY" -}}
{{- end -}}

{{- define "vector.cluster.http.health.port" -}}
{{-  printf "8686"  -}}
{{- end -}}

{{- define "vector.cluster.http.health.endpoint" -}}
{{-  printf "%s://%s:%d" (include "vector.otlp.scheme" .) (include "vector.fullname" .) (include "vector.cluster.http.health.port" . | int )  -}}
{{- end -}}

{{- define "vector.cluster.http.health.url" -}}
{{-  printf "%s/health" (include "vector.cluster.http.health.endpoint" .) -}}
{{- end -}}

{{- define "vector.otlp.scheme" -}}
http
{{- end -}}

{{- define "vector.cluster.otlp.grpc.logs.port" -}}
{{-  printf "4317"  -}}
{{- end -}}

{{- define "vector.cluster.otlp.grpc.logs.endpoint" -}}
{{-  printf "%s:%d" (include "vector.fullname" .) (include "vector.cluster.otlp.grpc.logs.port" . | int )  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.logs.port" -}}
{{-  printf "4318"  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.logs.endpoint" -}}
{{-  printf "%s://%s:%d" (include "vector.otlp.scheme" .) (include "vector.fullname" .) (include "vector.cluster.otlp.http.logs.port" . | int )  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.logs.url" -}}
{{-  printf "%s/v1/logs" (include "vector.cluster.otlp.http.logs.endpoint" .) -}}
{{- end -}}

{{- define "vector.cluster.json.logs.port" -}}
{{- printf "4319" -}}
{{- end -}}

{{- define "vector.incloud.json.logs.url" -}}
{{- printf "%s/logs" (include "incloud.ingestion.json.url" .) -}}
{{- end -}}

{{- define "vector.cluster.json.tables.write.path" -}}
{{-  printf "/ingest/v2/json/table/write" -}}
{{- end -}}

{{- define "vector.cluster.otlp.grpc.traces.port" -}}
{{-  printf "4327"  -}}
{{- end -}}

{{- define "vector.cluster.otlp.grpc.traces.endpoint" -}}
{{-  printf "%s:%d" (include "vector.fullname" .) (include "vector.cluster.otlp.grpc.traces.port" . | int )  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.traces.port" -}}
{{-  printf "4328"  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.traces.endpoint" -}}
{{-  printf "%s://%s:%d" (include "vector.otlp.scheme" .) (include "vector.fullname" .) (include "vector.cluster.otlp.http.traces.port" . | int )  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.traces-as-logs.url" -}}
{{-  printf "%s/v1/logs" (include "vector.cluster.otlp.http.traces.endpoint" .) -}}
{{- end -}}

{{- define "vector.traceRows.rendered" -}}
{{- $sources := .Values.vector.customComponents.sources.overrideSources -}}
{{- $transforms := .Values.vector.customComponents.transforms.overrideTransforms -}}
{{- if and (or (not $sources) (hasKey $sources "otel_trace_rows")) (or (not $transforms) (and (hasKey $transforms "trace_rows_as_logs") (hasKey $transforms "traces_from_trace_rows"))) -}}
true
{{- end -}}
{{- end -}}

{{- define "vector.nativeTracesRouted" -}}
{{- $custom := .Values.vector.customComponents -}}
{{- $missesTraceRows := false -}}
{{- range $component := concat (values ($custom.transforms.extraTransforms | default dict)) (values ($custom.transforms.overrideTransforms | default dict)) (values ($custom.sinks.extraSinks | default dict)) -}}
{{- $inputs := get ($component | default dict) "inputs" | default list -}}
{{- if and (has "traces_from_logs" $inputs) (not (has "traces_from_trace_rows" $inputs)) -}}
{{- $missesTraceRows = true -}}
{{- end -}}
{{- end -}}
{{- if and (include "vector.traceRows.rendered" .) (has "traces_from_trace_rows" .Values.vector.tracesPipeline.inputs) (not $custom.sinks.overrideSinks) (not $missesTraceRows) -}}
true
{{- end -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.trace-rows.port" -}}
{{-  printf "4358"  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.trace-rows.url" -}}
{{-  printf "%s://%s:%d/v1/traces" (include "vector.otlp.scheme" .) (include "vector.fullname" .) (include "vector.cluster.otlp.http.trace-rows.port" . | int) -}}
{{- end -}}

{{- define "vector.cluster.json.traces-as-logs.port" -}}
{{- printf "4329" -}}
{{- end -}}

{{- define "vector.incloud.json.traces-as-logs.url" -}}
{{- printf "%s/traces-as-logs" (include "incloud.ingestion.json.url" .) -}}
{{- end -}}

{{- define "vector.cluster.otlp.grpc.custom.port" -}}
{{-  printf "4337"  -}}
{{- end -}}

{{- define "vector.cluster.otlp.grpc.custom.endpoint" -}}
{{-  printf "%s:%d" (include "vector.fullname" .) (include "vector.cluster.otlp.grpc.custom.port" . | int )  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.custom.port" -}}
{{-  printf "4338"  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.custom.endpoint" -}}
{{-  printf "%s://%s:%d" (include "vector.otlp.scheme" .) (include "vector.fullname" .) (include "vector.cluster.otlp.http.custom.port" . | int )  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.custom.url" -}}
{{-  printf "%s/v1/logs" (include "vector.cluster.otlp.http.custom.endpoint" .) -}}
{{- end -}}

{{- define "vector.cluster.json.events.port" -}}
{{- printf "4359" -}}
{{- end -}}

{{- define "vector.incloud.json.events.url" -}}
{{- printf "%s/events" (include "incloud.ingestion.json.url" .) -}}
{{- end -}}

{{- define "vector.cluster.json.entities.port" -}}
{{- printf "4369" -}}
{{- end -}}

{{- define "vector.incloud.json.entities.url" -}}
{{- printf "%s/entities" (include "incloud.ingestion.json.url" .) -}}
{{- end -}}

{{- define "vector.cluster.json.measurements.port" -}}
{{- printf "4379" -}}
{{- end -}}

{{- define "vector.incloud.json.measurements.url" -}}
{{- printf "%s/measurements" (include "incloud.ingestion.json.url" .) -}}
{{- end -}}

{{- define "vector.incloud.json.session_replay.url" -}}
{{- printf "%s/session_replay" (include "incloud.ingestion.json.url" .) -}}
{{- end -}}

{{- define "vector.json.tables.write.profiling.path" -}}
{{- printf "%s/profiling" (include "vector.cluster.json.tables.write.path" .) -}}
{{- end -}}

{{- define "vector.cluster.otlp.grpc.monitors.port" -}}
{{-  printf "4347"  -}}
{{- end -}}

{{- define "vector.cluster.otlp.grpc.monitors.endpoint" -}}
{{-  printf "%s:%d" (include "vector.fullname" .) (include "vector.cluster.otlp.grpc.monitors.port" . | int )  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.monitors.port" -}}
{{-  printf "4348"  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.monitors.endpoint" -}}
{{-  printf "%s://%s:%d" (include "vector.otlp.scheme" .) (include "vector.fullname" .) (include "vector.cluster.otlp.http.monitors.port" . | int )  -}}
{{- end -}}

{{- define "vector.cluster.otlp.http.monitors.url" -}}
{{-  printf "%s/v1/logs" (include "vector.cluster.otlp.http.monitors.endpoint" .) -}}
{{- end -}}

{{- define "vector.tracesAsLogs.otlp.http.url" -}}
{{- if .Values.global.vector.tracesAsLogs.otlp.overrideHttpURL -}}
    {{- print .Values.global.vector.tracesAsLogs.otlp.overrideHttpURL -}}
{{- else -}}
    {{- include "vector.cluster.otlp.http.traces-as-logs.url" . -}}
{{- end -}}
{{- end -}}

{{- define "vector.logs.otlp.http.url" -}}
{{- if .Values.global.vector.logs.otlp.overrideHttpURL -}}
    {{- print .Values.global.vector.logs.otlp.overrideHttpURL -}}
{{- else -}}
    {{- include "vector.cluster.otlp.http.logs.url" . -}}
{{- end -}}
{{- end -}}

{{- define "vector.custom.otlp.http.url" -}}
{{- if .Values.global.vector.custom.otlp.overrideHttpURL -}}
    {{- print .Values.global.vector.custom.otlp.overrideHttpURL -}}
{{- else -}}
    {{- include "vector.cluster.otlp.http.custom.url" . -}}
{{- end -}}
{{- end -}}

{{/* Internal-Kong variants, used only by callers that explicitly opt in (see _sensor.tpl) - path must match the routes configured under incloud-ingress.internalIngress.routes */}}
{{- define "vector.internalIngress.url.base" -}}
{{- $internalIngress := (index .Values "incloud-ingress" "internalIngress") -}}
{{- if not $internalIngress.enabled -}}
{{- fail "internalIngress is enabled on a caller (e.g. global.ingestor.internalIngress.enabled) but incloud-ingress.internalIngress.enabled is false - both must be enabled together" -}}
{{- end -}}
{{- if not $internalIngress.service.http.enabled -}}
{{- fail "vector.internalIngress.url.base requires incloud-ingress.internalIngress.service.http.enabled (HTTPS-only internal ingress is not supported)" -}}
{{- end -}}
{{- printf "http://%s.%s.svc.cluster.local:%d" $internalIngress.service.name .Release.Namespace ($internalIngress.service.http.port | int) -}}
{{- end -}}

{{- define "vector.internalIngress.tracesAsLogs.otlp.http.url" -}}
{{- if .Values.global.vector.tracesAsLogs.otlp.overrideHttpURL -}}
{{- fail "global.vector.tracesAsLogs.otlp.overrideHttpURL is set but this caller also has internalIngress enabled - the override would be silently ignored; unset one of them" -}}
{{- end -}}
{{- printf "%s%s" (include "vector.internalIngress.url.base" .) (get (urlParse (include "incloud.ingestion.otlp.http.traces-as-logs.url" .)) "path") -}}
{{- end -}}

{{- define "vector.internalIngress.traceRows.otlp.http.url" -}}
{{- printf "%s/ingest/v2/otlp/trace-rows" (include "vector.internalIngress.url.base" .) -}}
{{- end -}}

{{- define "vector.internalIngress.logs.otlp.http.url" -}}
{{- if .Values.global.vector.logs.otlp.overrideHttpURL -}}
{{- fail "global.vector.logs.otlp.overrideHttpURL is set but this caller also has internalIngress enabled - the override would be silently ignored; unset one of them" -}}
{{- end -}}
{{- printf "%s%s" (include "vector.internalIngress.url.base" .) (get (urlParse (include "incloud.ingestion.otlp.http.logs.url" .)) "path") -}}
{{- end -}}

{{- define "vector.internalIngress.custom.otlp.http.url" -}}
{{- if .Values.global.vector.custom.otlp.overrideHttpURL -}}
{{- fail "global.vector.custom.otlp.overrideHttpURL is set but this caller also has internalIngress enabled - the override would be silently ignored; unset one of them" -}}
{{- end -}}
{{- printf "%s%s" (include "vector.internalIngress.url.base" .) (get (urlParse (include "incloud.ingestion.otlp.http.custom.url" .)) "path") -}}
{{- end -}}

{{- define "vector.cluster.json.table.write.port" -}}
{{-  printf "4350"  -}}
{{- end -}}

{{- define "vector.cluster.json.table.write.endpoint" -}}
{{-  printf "%s://%s:%d" (include "vector.otlp.scheme" .) (include "vector.fullname" .) (include "vector.cluster.json.table.write.port" . | int )  -}}
{{- end -}}

{{- define "vector.json.tables.write.metrics_metadata.path" -}}
{{-  printf "%s/metrics_metadata" (include "vector.cluster.json.tables.write.path" .) -}}
{{- end -}}

{{- define "vector.cluster.json.table.write.metrics_metadata.url" -}}
{{-  printf "%s%s" (include "vector.cluster.json.table.write.endpoint" .) (include "vector.json.tables.write.metrics_metadata.path" . )  -}}
{{- end -}}

{{- define "vector.incloud.json.table.write.metrics_metadata.url" -}}
{{- printf "https://%s%s" .Values.global.ingress.site (include "vector.json.tables.write.metrics_metadata.path" . )  -}}
{{- end -}}

{{- define "vector.json.table.write.metrics_metadata.url" -}}
{{- if .Values.global.backend.enabled -}}
    {{- include "vector.cluster.json.table.write.metrics_metadata.url" . -}}
{{- else if .Values.global.ingress.site -}}
    {{- include "vector.incloud.json.table.write.metrics_metadata.url" . -}}
{{- else if not .Values.global.backend.enabled -}}
    {{- fail "A valid global.ingress.site is required!" -}}
{{- end -}}
{{- end -}}

{{- define "vector.json.tables.write.aws_billing_report.path" -}}
{{-  printf "%s/aws_billing_report" (include "vector.cluster.json.tables.write.path" .) -}}
{{- end -}}

{{- define "vector.cluster.json.table.write.aws_billing_report.url" -}}
{{-  printf "%s%s" (include "vector.cluster.json.table.write.endpoint" .) (include "vector.json.tables.write.aws_billing_report.path" . )  -}}
{{- end -}}

{{- define "vector.incloud.json.table.write.aws_billing_report.url" -}}
{{- printf "https://%s%s" .Values.global.ingress.site (include "vector.json.tables.write.aws_billing_report.path" . )  -}}
{{- end -}}

{{- define "vector.json.table.write.aws_billing_report.url" -}}
{{- if .Values.global.backend.enabled -}}
    {{- include "vector.cluster.json.table.write.aws_billing_report.url" . -}}
{{- else if .Values.global.ingress.site -}}
    {{- include "vector.incloud.json.table.write.aws_billing_report.url" . -}}
{{- else if not .Values.global.backend.enabled -}}
    {{- fail "A valid global.ingress.site is required!" -}}
{{- end -}}
{{- end -}}

{{- define "vector.json.tables.write.aws_cost_reports.path" -}}
{{-  printf "%s/aws_cost_reports" (include "vector.cluster.json.tables.write.path" .) -}}
{{- end -}}

{{- define "vector.cluster.json.table.write.aws_cost_reports.url" -}}
{{-  printf "%s%s" (include "vector.cluster.json.table.write.endpoint" .) (include "vector.json.tables.write.aws_cost_reports.path" . )  -}}
{{- end -}}

{{- define "vector.incloud.json.table.write.aws_cost_reports.url" -}}
{{- printf "https://%s%s" .Values.global.ingress.site (include "vector.json.tables.write.aws_cost_reports.path" . )  -}}
{{- end -}}

{{- define "vector.json.table.write.aws_cost_reports.url" -}}
{{- if .Values.global.backend.enabled -}}
    {{- include "vector.cluster.json.table.write.aws_cost_reports.url" . -}}
{{- else if .Values.global.ingress.site -}}
    {{- include "vector.incloud.json.table.write.aws_cost_reports.url" . -}}
{{- else if not .Values.global.backend.enabled -}}
    {{- fail "A valid global.ingress.site is required!" -}}
{{- end -}}
{{- end -}}

{{- define "vector.json.tables.write.ai_goals.path" -}}
{{- printf "/ingest/v2/json/table/internal/ai_goals" -}}
{{- end -}}

{{- define "vector.json.tables.write.ai_goal_assignments.path" -}}
{{- printf "/ingest/v2/json/table/internal/ai_goal_assignments" -}}
{{- end -}}

{{- define "vector.json.tables.write.ai_eval_results_goals.path" -}}
{{- printf "/ingest/v2/json/table/internal/ai_eval_results_goals" -}}
{{- end -}}

{{- define "vector.internalIngress.ai_eval_results_goals.url" -}}
{{- printf "%s%s" (include "vector.internalIngress.url.base" .) (include "vector.json.tables.write.ai_eval_results_goals.path" .) -}}
{{- end -}}

{{- define "vector.internalIngress.ai_goals.url" -}}
{{- printf "%s%s" (include "vector.internalIngress.url.base" .) (include "vector.json.tables.write.ai_goals.path" .) -}}
{{- end -}}

{{- define "vector.internalIngress.ai_goal_assignments.url" -}}
{{- printf "%s%s" (include "vector.internalIngress.url.base" .) (include "vector.json.tables.write.ai_goal_assignments.path" .) -}}
{{- end -}}

{{- define "vector.aiResults.enabled" -}}
{{- if and .Values.global.backend.enabled .Values.global.aiO11yService.enabled .Values.global.aiO11yService.workerEnabled -}}
true
{{- end -}}
{{- end -}}

{{- define "vector.aiWriteOnce.enabled" -}}
{{- if and (include "vector.aiResults.enabled" .) (include "ai-o11y-service.goalsWriteOnce" .) -}}
true
{{- end -}}
{{- end -}}

{{- define "vector.aiWriteOnceViaObjectStorage" -}}
{{- if and (include "vector.aiWriteOnce.enabled" .) (not .Values.vector.customComponents.sinks.overrideSinks) -}}
{{- include "vector.awsCostReportsViaObjectStorage" . -}}
{{- end -}}
{{- end -}}

{{- define "vector.health.http.url" -}}
{{- if .Values.global.vector.health.overrideHttpURL -}}
    {{- print .Values.global.vector.health.overrideHttpURL -}}
{{- else if .Values.global.backend.enabled -}}
    {{- include "vector.cluster.http.health.url" . -}}
{{- else if .Values.global.ingress.site -}}
    {{- include "incloud.ingestion.otlp.health.url" . -}}
{{- else -}}
    {{- fail "A valid global.ingress.site or global.vector.health.overrideHttpURL is required!" -}}
{{- end -}}
{{- end -}}

{{- define "vector.config.sinks.telemetry" -}}
telemtry_prometheus_sink:
        type: prometheus_exporter
        inputs:
          - enriched_telemetry_metrics
{{- end -}}

{{- define "vector.config.transforms.telemetry" -}}
enriched_telemetry_metrics:
  type: remap
  inputs:
      - telemetry_metrics
  source: |-
{{ if .Values.global.backend.enabled }}
    .tags.vector_type = "backend"
{{ else }}
    .tags.vector_type = "front"
{{ end }}
{{- end -}}

{{- define "vector.config.sources.telemetry" -}}
telemetry_metrics:
  type: internal_metrics
{{- end -}}

{{/* Ingestion metrics transforms - calculate body_length and emit counters for logs and traces */}}
{{/* Only rendered when ingestionMetrics is enabled AND no override modes are active */}}
{{/* Uses pipelineOutputFromSteps to consume the same pipeline output as normal sinks (after dropOldLogs, etc.) */}}
{{- define "vector.config.transforms.ingestionMetrics" -}}
{{- if and .Values.vector.ingestionMetrics.enabled (not .Values.vector.customComponents.transforms.overrideTransforms) (not .Values.vector.customComponents.sources.overrideSources) (not .Values.vector.customComponents.sinks.overrideSinks) }}
# Logs ingestion metrics pipeline: prep -> log_to_metric
logs_ingestion_metrics_prep:
  inputs:
{{ include "pipelineOutputFromSteps" (dict "pipeline" .Values.vector.logsPipeline) | indent 4 }}
  type: remap
  source: |-
    if !exists(.body_length) || .body_length == 0 {
      .body_length = length(string(.body) ?? "")
    }
    .ingested_count = 1
    .signal_type = "logs"
    .env = string(.env) ?? ""
    .env_type = string(.env_type) ?? ""
    .cluster = string(.cluster) ?? ""
    .namespace = string(.namespace) ?? ""
    .workload = string(.workload) ?? ""
    .source = string(.source) ?? ""
logs_ingestion_to_metric:
  inputs:
    - logs_ingestion_metrics_prep
  type: log_to_metric
  metrics:
    - type: counter
      field: body_length
      name: ingestion_bytes_total
      namespace: groundcover_metrics
      increment_by_value: true
      tags:
        env: "{{ "{{" }} env {{ "}}" }}"
        env_type: "{{ "{{" }} env_type {{ "}}" }}"
        cluster: "{{ "{{" }} cluster {{ "}}" }}"
        namespace: "{{ "{{" }} namespace {{ "}}" }}"
        workload: "{{ "{{" }} workload {{ "}}" }}"
        source: "{{ "{{" }} source {{ "}}" }}"
        signal_type: "{{ "{{" }} signal_type {{ "}}" }}"
        instance: "${MY_POD_NAME}"
    - type: counter
      field: ingested_count
      name: ingestion_count_total
      namespace: groundcover_metrics
      increment_by_value: true
      tags:
        env: "{{ "{{" }} env {{ "}}" }}"
        env_type: "{{ "{{" }} env_type {{ "}}" }}"
        cluster: "{{ "{{" }} cluster {{ "}}" }}"
        namespace: "{{ "{{" }} namespace {{ "}}" }}"
        workload: "{{ "{{" }} workload {{ "}}" }}"
        source: "{{ "{{" }} source {{ "}}" }}"
        signal_type: "{{ "{{" }} signal_type {{ "}}" }}"
        instance: "${MY_POD_NAME}"
# Traces ingestion metrics pipeline: prep -> log_to_metric
traces_ingestion_metrics_prep:
  inputs:
{{ include "pipelineOutputFromSteps" (dict "pipeline" .Values.vector.tracesPipeline) | indent 4 }}
  type: remap
  source: |-
    if !exists(.body_length) || .body_length == 0 {
      request_body_len = length(string(.request_body) ?? "")
      response_body_len = length(string(.response_body) ?? "")
      request_headers_len = length(keys(object(.http_request_headers) ?? {})) * 60
      response_headers_len = length(keys(object(.http_response_headers) ?? {})) * 60
      string_attrs_len = length(keys(object(.string_attributes) ?? {})) * 60
      float_attrs_len = length(keys(object(.float_attributes) ?? {})) * 38
      .body_length = request_body_len + response_body_len + request_headers_len + response_headers_len + string_attrs_len + float_attrs_len
    }
    .ingested_count = 1
    .signal_type = "traces"
    .env = string(.env) ?? ""
    .env_type = string(.env_type) ?? ""
    .cluster = string(.cluster) ?? ""
    .namespace = string(.namespace) ?? ""
    .workload = string(.workload) ?? ""
    .source = string(.source) ?? ""
traces_ingestion_to_metric:
  inputs:
    - traces_ingestion_metrics_prep
  type: log_to_metric
  metrics:
    - type: counter
      field: body_length
      name: ingestion_bytes_total
      namespace: groundcover_metrics
      increment_by_value: true
      tags:
        env: "{{ "{{" }} env {{ "}}" }}"
        env_type: "{{ "{{" }} env_type {{ "}}" }}"
        cluster: "{{ "{{" }} cluster {{ "}}" }}"
        namespace: "{{ "{{" }} namespace {{ "}}" }}"
        workload: "{{ "{{" }} workload {{ "}}" }}"
        source: "{{ "{{" }} source {{ "}}" }}"
        signal_type: "{{ "{{" }} signal_type {{ "}}" }}"
        instance: "${MY_POD_NAME}"
    - type: counter
      field: ingested_count
      name: ingestion_count_total
      namespace: groundcover_metrics
      increment_by_value: true
      tags:
        env: "{{ "{{" }} env {{ "}}" }}"
        env_type: "{{ "{{" }} env_type {{ "}}" }}"
        cluster: "{{ "{{" }} cluster {{ "}}" }}"
        namespace: "{{ "{{" }} namespace {{ "}}" }}"
        workload: "{{ "{{" }} workload {{ "}}" }}"
        source: "{{ "{{" }} source {{ "}}" }}"
        signal_type: "{{ "{{" }} signal_type {{ "}}" }}"
        instance: "${MY_POD_NAME}"
{{- end }}
{{- end -}}

{{/* Ingestion metrics sink - sends metrics to metrics-ingester via prometheus remote write with 60s flush */}}
{{/* Only rendered when ingestionMetrics is enabled AND no override modes are active */}}
{{- define "vector.config.sinks.ingestionMetrics" -}}
{{- if and .Values.vector.ingestionMetrics.enabled (not .Values.vector.customComponents.transforms.overrideTransforms) (not .Values.vector.customComponents.sources.overrideSources) (not .Values.vector.customComponents.sinks.overrideSinks) }}
ingestion_metrics_sink:
  inputs:
    - logs_ingestion_to_metric
    - traces_ingestion_to_metric
  type: prometheus_remote_write
  endpoint: '{{ include "metrics-ingester.cluster.http.write.url" . }}'
  batch:
    timeout_secs: 60
  healthcheck:
    enabled: false
  expire_metrics_secs: 1800
{{- end }}
{{- end -}}

{{/*
Parquet encoding overrides merged onto the AWS s3 sinks when vector.parquetSchemas.enabled
is true: move each sink off its default v4 path and back onto the v3 one, drop the gzip codec
(parquet is self-compressed with zstd), and encode batches as Parquet against the mounted
schema file. The key_prefix values MUST stay in lockstep with the s3QueueV3*Path constants
in internal/schema_manager/tables (each carries the category's schema version, e.g. logs_v3).
This is AWS-only: gcs/azure sinks stay JSON on v4 (vector cannot write parquet to them at all).
*/}}
{{- define "vector.parquetSinkOverrides" -}}
logs:
  s3_logs:
    key_prefix: "v3/logs_v3/"
    compression: "none"
    batch_encoding:
      codec: parquet
      schema_mode: relaxed
      schema_file: /etc/vector/parquet-schemas/logs_v3.schema
      compression:
        algorithm: zstd
        level: 3
traces:
  s3_traces:
    key_prefix: "v3/traces_v2/"
    compression: "none"
    batch_encoding:
      codec: parquet
      schema_mode: relaxed
      schema_file: /etc/vector/parquet-schemas/traces_v2.schema
      compression:
        algorithm: zstd
        level: 3
custom:
  s3_entities:
    key_prefix: "v3/entities_v2/"
    compression: "none"
    batch_encoding:
      codec: parquet
      schema_mode: relaxed
      schema_file: /etc/vector/parquet-schemas/entities_v2.schema
      compression:
        algorithm: zstd
        level: 3
  s3_measurements:
    key_prefix: "v3/measurements/"
    compression: "none"
    batch_encoding:
      codec: parquet
      schema_mode: relaxed
      schema_file: /etc/vector/parquet-schemas/measurements.schema
      compression:
        algorithm: zstd
        level: 3
  s3_events:
    key_prefix: "v3/events_v2/"
    compression: "none"
    batch_encoding:
      codec: parquet
      schema_mode: relaxed
      schema_file: /etc/vector/parquet-schemas/events_v2.schema
      compression:
        algorithm: zstd
        level: 3
  s3_session_replay:
    key_prefix: "v3/session_replay/"
    compression: "none"
    batch_encoding:
      codec: parquet
      schema_mode: relaxed
      schema_file: /etc/vector/parquet-schemas/session_replay.schema
      compression:
        algorithm: zstd
        level: 3
  s3_monitors:
    key_prefix: "v3/monitors_v5/"
    compression: "none"
    batch_encoding:
      codec: parquet
      schema_mode: relaxed
      schema_file: /etc/vector/parquet-schemas/monitors_v5.schema
      compression:
        algorithm: zstd
        level: 3
  s3_metrics_metadata:
    key_prefix: "v3/metrics_metadata/"
    compression: "none"
    batch_encoding:
      codec: parquet
      schema_mode: relaxed
      schema_file: /etc/vector/parquet-schemas/metrics_metadata.schema
      compression:
        algorithm: zstd
        level: 3
{{- end -}}

{{/* Emit VRL coercing every value of the given Map(String,String) fields to a string (parquet encoding is strict). */}}
{{- define "vector.parquetStringifyVRL" -}}
{{- $lines := list -}}
{{- range $f := .fields -}}
{{- $lines = append $lines (printf "if is_object(.%s) {\n    .%s = map_values(object!(.%s)) -> |value| { to_string(value) ?? encode_json(value) }\n}" $f $f $f) -}}
{{- end -}}
{{- join "\n" $lines -}}
{{- end -}}

{{- define "vector.config.transforms.aiResults" -}}
{{- if include "vector.aiResults.enabled" . }}
{{- $transforms := .Values.vector.customComponents.transforms }}
{{- $custom := or $transforms.overrideTransforms $transforms.extraTransforms (dict) }}
{{- if not (hasKey $custom "json_table_write") }}
  json_table_write:
    type: remap
    inputs: [http_table_write]
    source: |-
      if is_object(%http_server.headers) { . = merge!(%http_server.headers, .) }
      if is_object(%http_server.query_parameters) { . = merge!(., %http_server.query_parameters) }
      if !exists(.timestamp) { .timestamp = %vector.ingest_timestamp }
      if !exists(.source_type) { .source_type = %vector.source_type }
      .path = %http_server.path
{{- end }}
{{- if not (hasKey $custom "ai_results_routing") }}
  ai_results_routing:
    type: route
    inputs: [json_table_write]
    reroute_unmatched: false
    route:
      ai_goals: '%http_server.path == {{ include "vector.json.tables.write.ai_goals.path" . | quote }}'
      ai_goal_assignments: '%http_server.path == {{ include "vector.json.tables.write.ai_goal_assignments.path" . | quote }}'
{{- if include "vector.aiWriteOnce.enabled" . }}
      ai_eval_results_goals: '%http_server.path == {{ include "vector.json.tables.write.ai_eval_results_goals.path" . | quote }}'
{{- end }}
{{- end }}
{{- end }}
{{- end -}}

{{- define "vector.config.sinks.aiResults" -}}
{{- if and (include "vector.aiResults.enabled" .) (not (include "vector.aiWriteOnceViaObjectStorage" .)) -}}
{{- $sinks := .Values.vector.customComponents.sinks -}}
{{- $custom := or $sinks.overrideSinks $sinks.extraSinks (dict) -}}
{{- $direct := ternary $sinks.aiWriteOnce $sinks.aiResults (eq (include "vector.aiWriteOnce.enabled" .) "true") -}}
{{- range $name, $config := $direct -}}
{{- if not (hasKey $custom $name) -}}
{{- tpl (toYaml (dict $name $config)) $ | nindent 2 }}
{{- end -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "vector.config.customConfig" -}}
{{- $components := .Values.vector.customComponents -}}
{{- /* All gated on vector.parquetSchemas.enabled (the if below): parquet sink encoding + traces stringify step + drop api.playground/graphql (rejected by vector >=0.55). */ -}}
{{- if (dig "parquetSchemas" "enabled" false .Values.vector) -}}
{{- if hasKey .Values.vector.customComponents.sinks "s3" -}}
{{- $_ := mergeOverwrite .Values.vector.customComponents.sinks.s3 (fromYaml (include "vector.parquetSinkOverrides" .)) -}}
{{- /* Stringify traces string_attributes for the json_traces passthrough (Go handles the rest); appended as a traces-pipeline tail step feeding s3_traces. */ -}}
{{- $tracesStep := dict "name" "parquet_stringify_traces" "transform" (dict "type" "remap" "source" (include "vector.parquetStringifyVRL" (dict "fields" (list "string_attributes")))) -}}
{{- $_ := set .Values.vector.tracesPipeline "extraSteps" (append .Values.vector.tracesPipeline.extraSteps $tracesStep) -}}
{{- end -}}
{{- end -}}
{{- if not (include "vector.traceRows.rendered" .) -}}
{{- $_ := set .Values.vector.tracesPipeline "inputs" (without .Values.vector.tracesPipeline.inputs "traces_from_trace_rows") -}}
{{- with .Values.vector.customComponents.transforms.default -}}
{{- $_ := unset . "trace_rows_as_logs" -}}
{{- $_ := unset . "traces_from_trace_rows" -}}
{{- end -}}
{{- end -}}

{{ if .Values.vector.customGlobalConfig }}
{{- tpl (toYaml .Values.vector.customGlobalConfig) $ }}
{{ end }}

{{- $sources := $components.sources }}
{{- if include "vector.aiResults.enabled" . }}
{{- $sources = deepCopy $sources }}
{{- $custom := or $sources.overrideSources $sources.extraSources (dict) }}
{{- if hasKey $custom "http_table_write" }}
{{- fail "http_table_write is reserved when AI result routing is enabled; configure json_table_write instead" }}
{{- end }}
{{- $listener := default $sources.json.json_table_write $custom.json_table_write }}
{{- $path := tpl (default "" $listener.path) . }}
{{- if eq $path (include "vector.cluster.json.tables.write.path" .) "/ingest/v2/json/table" }}
{{- $_ := set $listener "path" "/ingest/v2/json/table" }}
{{- $_ := set $listener "strict_path" false }}
{{- end }}
{{- $_ := set $listener "log_namespace" true }}
{{- $target := or $sources.overrideSources $sources.json }}
{{- range $layer := list $sources.json $sources.extraSources $sources.overrideSources }}
{{- if $layer }}{{- $_ := unset $layer "json_table_write" }}{{- end }}
{{- end }}
{{- $_ := set $target "http_table_write" $listener }}
{{- end }}

sources:
{{- include "vector.config.sources.telemetry" . | nindent 2 }}
{{ if $sources.overrideSources }}
{{- tpl (toYaml $sources.overrideSources) $ | nindent 2 -}}
{{ else }}
{{ if $sources.extraSources }}
{{- tpl (toYaml $sources.extraSources) $ | nindent 2 }}
{{ end }}
{{- tpl (toYaml $sources.otel) $ | nindent 2 }}
{{- tpl (toYaml $sources.json) $ | nindent 2 }}
{{- tpl (toYaml $sources.metrics) $ | nindent 2 }}
{{- tpl (toYaml $sources.empty) $ | nindent 2 }}
{{ end }}

transforms:
{{- include "vector.config.transforms.telemetry" . | nindent 2 }}
{{- include "vector.config.transforms.ingestionMetrics" . | nindent 2 }}
{{- include "vector.config.transforms.aiResults" . }}
{{ if .Values.vector.customComponents.transforms.overrideTransforms }}
{{- tpl (toYaml .Values.vector.customComponents.transforms.overrideTransforms) $ | nindent 2 -}}
{{ else }}
{{ if .Values.vector.customComponents.transforms.extraTransforms }}
{{- tpl (toYaml .Values.vector.customComponents.transforms.extraTransforms) $ | nindent 2 }}
{{ end }}
{{- tpl (toYaml .Values.vector.customComponents.transforms.default) $ | nindent 2 }}
{{- tpl (include "createPipelineStages" (dict "pipeline" .Values.vector.logsPipeline)) $ }}
{{- tpl (include "createPipelineStages" (dict "pipeline" .Values.vector.tracesPipeline)) $ }}
{{- tpl (include "createEventsPipelines" (dict "pipelines" .Values.vector.eventsPipelines)) $ -}}
{{- tpl (include "logsToEventsTransform" (dict "pipelines" .Values.vector.eventsPipelines "transform" .Values.vector.customComponents.transforms.logs_to_events)) $ }}
{{ end }}

sinks:
{{- include "vector.config.sinks.aiResults" . }}
{{ if .Values.vector.customComponents.sinks.overrideSinks }}
{{- tpl (toYaml .Values.vector.customComponents.sinks.overrideSinks) $ | nindent 2 -}}
{{ else }}
{{- include "vector.config.sinks.telemetry" . | nindent 2 }}
{{- include "vector.config.sinks.ingestionMetrics" . | nindent 2 }}
{{ if .Values.vector.customComponents.sinks.extraSinks }}
{{- tpl (toYaml .Values.vector.customComponents.sinks.extraSinks) $ | nindent 2 }}
{{ end }}
{{- tpl (toYaml .Values.vector.customComponents.sinks.metrics) $ | nindent 2 }}
{{ if .Values.global.backend.enabled }} {{- /* these sinks are always local only, no matter of ingestion mode */ -}}
{{- tpl (toYaml (dict "clickhouse_aws_billing_report" .Values.vector.customComponents.sinks.local.custom.clickhouse_aws_billing_report)) $ | nindent 2 }}
{{- if not (include "vector.awsCostReportsViaObjectStorage" .) }}
{{- tpl (toYaml (dict "clickhouse_aws_cost_reports" .Values.vector.customComponents.sinks.local.custom.clickhouse_aws_cost_reports)) $ | nindent 2 }}
{{- end }}
{{ end }}
{{- /* ingestion modes */ -}}
{{ if and (not (empty .Values.vector.objectStorage.s3Bucket)) .Values.vector.objectStorage.allowed }} {{- /* ingestion using s3 */}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.logsPipeline "sinks" .Values.vector.customComponents.sinks.s3.logs)) $ -}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.tracesPipeline "sinks" .Values.vector.customComponents.sinks.s3.traces)) $ -}}
{{- tpl (toYaml .Values.vector.customComponents.sinks.s3.custom) $ | nindent 2 }}
{{- if (include "bucket-streamer.enabled" .) }}
{{- tpl (toYaml .Values.vector.customComponents.sinks.s3.awsCostReports) $ | nindent 2 }}
{{- end }}
{{- if include "vector.aiWriteOnceViaObjectStorage" . }}
{{- tpl (toYaml .Values.vector.customComponents.sinks.s3.aiWriteOnce) $ | nindent 2 }}
{{- end }}
{{- /* Standby duplicate writes: same bucket, but every sink's key_prefix
       gets the standby prefix prepended. The prefix is required non-empty
       so we don't accidentally re-emit to the primary path. Backups are
       intentionally NOT duplicated for the standby. vector.standbyCluster.disableSinks
       skips this independently of the required prefix, for a customer whose
       db-manager standby ingestion doesn't need vector's duplicated copies. */ -}}
{{ if and .Values.global.clickhouse.ha.enabled (not (empty .Values.dbManager.standbyCluster.objectStoragePathPrefix)) (not .Values.vector.standbyCluster.disableSinks) }}
{{- tpl (include "vector.renderStandbySinks" (dict "root" $ "sourceKey" "s3" "prefixField" "key_prefix")) $ }}
{{ end }}
{{ else if and (not (empty .Values.vector.objectStorage.gcsBucket)) .Values.vector.objectStorage.allowed }} {{- /* ingestion using gcs */}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.logsPipeline "sinks" .Values.vector.customComponents.sinks.gcs.logs)) $ -}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.tracesPipeline "sinks" .Values.vector.customComponents.sinks.gcs.traces )) $ -}}
{{- tpl (toYaml .Values.vector.customComponents.sinks.gcs.custom) $ | nindent 2 }}
{{- if (include "bucket-streamer.enabled" .) }}
{{- tpl (toYaml .Values.vector.customComponents.sinks.gcs.awsCostReports) $ | nindent 2 }}
{{- end }}
{{- if include "vector.aiWriteOnceViaObjectStorage" . }}
{{- tpl (toYaml .Values.vector.customComponents.sinks.gcs.aiWriteOnce) $ | nindent 2 }}
{{- end }}
{{ if and .Values.global.clickhouse.ha.enabled (not (empty .Values.dbManager.standbyCluster.objectStoragePathPrefix)) (not .Values.vector.standbyCluster.disableSinks) }}
{{- tpl (include "vector.renderStandbySinks" (dict "root" $ "sourceKey" "gcs" "prefixField" "key_prefix")) $ }}
{{ end }}
{{ else if and (not (empty .Values.vector.objectStorage.azureBlobContainer)) (not (empty .Values.vector.objectStorage.azureConnectionString)) .Values.vector.objectStorage.allowed }} {{- /* ingestion using azure blob */}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.logsPipeline "sinks" .Values.vector.customComponents.sinks.azure.logs)) $ -}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.tracesPipeline "sinks" .Values.vector.customComponents.sinks.azure.traces)) $ -}}
{{- tpl (toYaml .Values.vector.customComponents.sinks.azure.custom) $ | nindent 2 }}
{{- if (include "bucket-streamer.enabled" .) }}
{{- tpl (toYaml .Values.vector.customComponents.sinks.azure.awsCostReports) $ | nindent 2 }}
{{- end }}
{{- if include "vector.aiWriteOnceViaObjectStorage" . }}
{{- tpl (toYaml .Values.vector.customComponents.sinks.azure.aiWriteOnce) $ | nindent 2 }}
{{- end }}
{{ if and .Values.global.clickhouse.ha.enabled (not (empty .Values.dbManager.standbyCluster.objectStoragePathPrefix)) (not .Values.vector.standbyCluster.disableSinks) }}
{{- tpl (include "vector.renderStandbySinks" (dict "root" $ "sourceKey" "azure" "prefixField" "blob_prefix")) $ }}
{{ end }}
{{ else if .Values.global.backend.enabled }} {{- /* ingestion to local DB */}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.logsPipeline "sinks" .Values.vector.customComponents.sinks.local.logs)) $ -}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.tracesPipeline "sinks" .Values.vector.customComponents.sinks.local.traces)) $ -}}
{{- tpl (toYaml (dict "clickhouse_k8s_entities" .Values.vector.customComponents.sinks.local.custom.clickhouse_k8s_entities)) $ | nindent 2 }}
{{- tpl (toYaml (dict "clickhouse_measurements" .Values.vector.customComponents.sinks.local.custom.clickhouse_measurements)) $ | nindent 2 }}
{{- tpl (toYaml (dict "clickhouse_profiling" .Values.vector.customComponents.sinks.local.custom.clickhouse_profiling)) $ | nindent 2 }}
{{- tpl (toYaml (dict "clickhouse_session_replay" .Values.vector.customComponents.sinks.local.custom.clickhouse_session_replay)) $ | nindent 2 }}
{{- tpl (toYaml (dict "clickhouse_k8s_events" .Values.vector.customComponents.sinks.local.custom.clickhouse_k8s_events)) $ | nindent 2 }}
{{- tpl (toYaml (dict "clickhouse_rum_events" .Values.vector.customComponents.sinks.local.custom.clickhouse_rum_events)) $ | nindent 2 }}
{{- tpl (toYaml (dict "clickhouse_monitors" .Values.vector.customComponents.sinks.local.custom.clickhouse_monitors)) $ | nindent 2 }}
{{- tpl (toYaml (dict "clickhouse_metrics_metadata" .Values.vector.customComponents.sinks.local.custom.clickhouse_metrics_metadata)) $ | nindent 2 }}
{{ else }} {{- /* remote ingestion over ingress */}}
{{- tpl (include "remoteSinksWithTLS" .) $ }}
{{- end -}}
{{- /* backup sinks - created if backups is true, regardless of objectStorage.allowed */ -}}
{{ if and .Values.vector.objectStorage.backups (not (empty .Values.vector.objectStorage.s3Bucket)) }} {{- /* s3 backups */}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.logsPipeline "sinks" .Values.vector.customComponents.sinks.s3Backups.logs)) $ -}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.tracesPipeline "sinks" .Values.vector.customComponents.sinks.s3Backups.traces)) $ -}}
{{- end -}}
{{ if and .Values.vector.objectStorage.backups (not (empty .Values.vector.objectStorage.gcsBucket)) }} {{- /* gcs backups */}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.logsPipeline "sinks" .Values.vector.customComponents.sinks.gcsBackups.logs)) $ -}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.tracesPipeline "sinks" .Values.vector.customComponents.sinks.gcsBackups.traces)) $ -}}
{{- end -}}
{{ if and .Values.vector.objectStorage.backups (not (empty .Values.vector.objectStorage.azureBlobContainer)) (not (empty .Values.vector.objectStorage.azureConnectionString)) }} {{- /* azure backups */}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.logsPipeline "sinks" .Values.vector.customComponents.sinks.azureBackups.logs)) $ -}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.tracesPipeline "sinks" .Values.vector.customComponents.sinks.azureBackups.traces)) $ -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "createRemoteSinks" -}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.logsPipeline "sinks" .Values.vector.customComponents.sinks.remote.logs)) $ -}}
{{- tpl (include "createSinksOutput" (dict "pipeline" .Values.vector.tracesPipeline "sinks" .Values.vector.customComponents.sinks.remote.traces)) $ -}}
{{- tpl (toYaml .Values.vector.customComponents.sinks.remote.custom) $ | nindent 2 }}
{{- end -}}

{{- define "remoteSinksWithTLS" -}}
  {{- $tlsConfig := dict "tls" (dict "verify_certificate" (not .Values.global.ingestion.tls_skip_verify)) -}}
  {{- $remoteSinksYaml := include "createRemoteSinks" . -}}
  {{- $remoteSinks := fromYaml $remoteSinksYaml -}}

  {{- /* For each sink in the remoteSinks map, merge in the TLS configuration if sink is http and uri starts https  */ -}}
  {{- range $key, $sink := $remoteSinks }}
    {{ if and (eq $sink.type "http") (eq (get (urlParse $sink.uri) "scheme") "https")   }} 
    {{- $_ := set $remoteSinks $key (merge $sink $tlsConfig) -}}
    {{ end }}        
  {{- end }}

  {{- /* Render the final merged map as YAML, indented as desired */ -}}
  {{- toYaml $remoteSinks | nindent 2 }}
{{- end -}}

{{- define "createPipelineStages" -}}
{{ $allSteps := concat .pipeline.defaultSteps .pipeline.extraSteps }}
{{ if not (empty $allSteps) }}
{{- $previousStep := "" }}
{{- $index := 0 }}
{{- range $step := $allSteps }}
  {{ $step.name }}:
    inputs:
{{ if eq $index 0 }}
{{- toYaml $.pipeline.inputs | nindent 4 }}
{{ else }}
    -   {{ $previousStep }}
{{ end }}
{{ $step.transform | toYaml | nindent 4 }}
{{- $previousStep = $step.name }}
{{- $index = add $index 1 }}
{{- end }}
{{ end }}
{{ end }}

{{- define "createEventsPipelines" -}}
{{ range $k, $v := .pipelines }}
{{ $finalStep :=  (list (dict "name" (include "eventsPipelineFinalStepName" $k) "transform" (dict "type" "remap" "source" (printf ".event_type = \"%s\"" $k)) )) }}
{{- include "createPipelineStages" (dict "pipeline" (merge (dict "extraSteps" (concat $v.extraSteps $finalStep)) $v)) }}
{{ end }}
{{ end }}

{{- define "pipelineOutputFromSteps" -}}
{{ $allSteps := concat .pipeline.defaultSteps .pipeline.extraSteps }}
{{ if not (empty $allSteps) }}
{{- $lastStep := index $allSteps (sub (len $allSteps) 1) }}
{{ printf "- %s" $lastStep.name }}
{{ else }}
{{- toYaml $.pipeline.inputs | nindent 4 }}
{{ end }}
{{- end -}}

{{define "createSinksOutput"}}
{{- range $k, $v := .sinks }}
  {{ $k }}:
    inputs:
    {{- include "pipelineOutputFromSteps" (dict "pipeline" $.pipeline ) | nindent 4 }}
    {{ toYaml . | nindent 4 }}
{{ end }}
{{end}}

{{/*
Mirrors each primary object-storage sink (S3/GCS/Azure) as a "_standby"
sink with the standby path prefix prepended - other fields inherited via
deepCopy, so primary overrides (e.g. batch size) apply to standby too.
Prefix join must mirror schema_manager's applyObjectStorageQueueOverrides
(Trim then Join) - drift here silently misroutes standby reads/writes.
Backup sinks are intentionally not duplicated. Callers guard on
global.clickhouse.ha.enabled, a non-empty standby path prefix, and the
matching ingestion mode being active.
*/}}
{{/*
True when the cost rows take the object-storage path: bucket-streamer drains it
and one of the S3/GCS/Azure ingestion branches below renders the sink. With
bucket-streamer on but no Vector object-storage branch, the direct ClickHouse
sink must stay or the rows have nowhere to go.
*/}}
{{- define "vector.awsCostReportsViaObjectStorage" -}}
{{- $os := .Values.vector.objectStorage -}}
{{- if and (include "bucket-streamer.enabled" .) $os.allowed (or $os.s3Bucket $os.gcsBucket (and $os.azureBlobContainer $os.azureConnectionString)) -}}true{{- end -}}
{{- end -}}

{{- define "vector.renderStandbySinks" -}}
{{- $prefix := trimAll "/" .root.Values.dbManager.standbyCluster.objectStoragePathPrefix -}}
{{- $source := index .root.Values.vector.customComponents.sinks .sourceKey -}}
{{- $field := .prefixField -}}
{{- $standbyLogs := dict -}}
{{- range $name, $sink := $source.logs -}}
  {{- $copy := deepCopy $sink -}}
  {{- $orig := trimPrefix "/" (default "" (index $sink $field)) -}}
  {{- $_ := set $copy $field (printf "%s/%s" $prefix $orig) -}}
  {{- $_ := set $standbyLogs (printf "%s_standby" $name) $copy -}}
{{- end -}}
{{- include "createSinksOutput" (dict "pipeline" .root.Values.vector.logsPipeline "sinks" $standbyLogs) -}}
{{- $standbyTraces := dict -}}
{{- range $name, $sink := $source.traces -}}
  {{- $copy := deepCopy $sink -}}
  {{- $orig := trimPrefix "/" (default "" (index $sink $field)) -}}
  {{- $_ := set $copy $field (printf "%s/%s" $prefix $orig) -}}
  {{- $_ := set $standbyTraces (printf "%s_standby" $name) $copy -}}
{{- end -}}
{{- include "createSinksOutput" (dict "pipeline" .root.Values.vector.tracesPipeline "sinks" $standbyTraces) -}}
{{- $standbyCustom := dict -}}
{{- range $name, $sink := $source.custom -}}
  {{- $copy := deepCopy $sink -}}
  {{- $orig := trimPrefix "/" (default "" (index $sink $field)) -}}
  {{- $_ := set $copy $field (printf "%s/%s" $prefix $orig) -}}
  {{- $_ := set $standbyCustom (printf "%s_standby" $name) $copy -}}
{{- end -}}
{{- if (include "bucket-streamer.enabled" .root) -}}
{{- range $name, $sink := $source.awsCostReports -}}
  {{- $copy := deepCopy $sink -}}
  {{- $orig := trimPrefix "/" (default "" (index $sink $field)) -}}
  {{- $_ := set $copy $field (printf "%s/%s" $prefix $orig) -}}
  {{- $_ := set $standbyCustom (printf "%s_standby" $name) $copy -}}
{{- end -}}
{{- end -}}
{{- if include "vector.aiWriteOnceViaObjectStorage" .root -}}
{{- range $name, $sink := $source.aiWriteOnce -}}
  {{- $copy := deepCopy $sink -}}
  {{- $orig := trimPrefix "/" (default "" (index $sink $field)) -}}
  {{- $_ := set $copy $field (printf "%s/%s" $prefix $orig) -}}
  {{- $_ := set $standbyCustom (printf "%s_standby" $name) $copy -}}
{{- end -}}
{{- end -}}
{{- toYaml $standbyCustom | nindent 2 -}}
{{- end -}}

{{ define "logsToEventsTransform" }}
  logs_to_events_transform:
    inputs:
    - emptySource
    {{- range $k, $v := .pipelines }}
    - {{ include "eventsPipelineFinalStepName" $k }}
    {{- end }}
    {{ toYaml $.transform | nindent 4 }}
{{ end }}

{{- define "eventsPipelineFinalStepName" -}}
{{ printf "_final_%s" . -}}
{{ end }}
