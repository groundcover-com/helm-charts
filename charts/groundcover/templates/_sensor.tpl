{{- define "groundcover.sensor.receivers.remotewrite.enabled" -}}
  {{- if .sensorValues.metricIngestor -}}
    {{- .sensorValues.metricIngestor.serverEnabled -}}
  {{- else -}}
    {{- .sensorValues.receivers.remotewrite.enabled -}}
  {{- end -}}
{{- end -}}

{{- define "groundcover.sensor.receivers.remotewrite.port" -}}
  {{- if .sensorValues.metricIngestor -}}
    {{- .sensorValues.metricIngestor.serverPort -}}
  {{- else -}}
    {{- .sensorValues.receivers.remotewrite.port -}}
  {{- end -}}
{{- end -}}

{{- define "groundcover.sensor.config.deprecated" -}}
{{- if .sensorValues.metricIngestor -}}
metricIngestor:
  {{ if .sensorValues.ingestionEnabled }}
  serverEnabled: {{ .sensorValues.metricIngestor.serverEnabled }}
  serverPort: {{ .sensorValues.metricIngestor.serverPort }}
  {{ end }}
  {{ if .sensorValues.collectionEnabled }}
  scraperEnabled: {{ .sensorValues.metricIngestor.scraperEnabled }}
  maxScrapeSize: {{ .sensorValues.metricIngestor.maxScrapeSize }}
  {{ end }}
  usePrometheusCompatibleNaming: {{ .sensorValues.metricIngestor.usePrometheusCompatibleNaming }}
{{- end -}}
{{- end -}}

{{- define "groundcover.sensor.otelTracesAsLogs" -}}
{{- $value := lower (toString (dig "otelTracesAsLogs" true .sensorValues)) -}}
{{- if eq $value "auto" -}}
{{- not (and (not .Values.global.vector.tracesAsLogs.otlp.overrideHttpURL) (include "vector.useLocalVector" .) (include "vector.nativeTracesRouted" .)) -}}
{{- else -}}
{{- ne $value "false" -}}
{{- end -}}
{{- end -}}

{{- define "groundcover.sensor.traces.otlp.http.url" -}}
{{- $sensorValues := .sensorValues -}}
{{- $internalIngress := dig "internalIngress" "enabled" false $sensorValues -}}
{{- if eq (include "groundcover.sensor.otelTracesAsLogs" .) "true" -}}
{{- if $internalIngress }}{{ include "vector.internalIngress.tracesAsLogs.otlp.http.url" . }}{{ else }}{{ include "ingestion.traces.otlp.http.url" . }}{{ end -}}
{{- else if or .Values.global.vector.tracesAsLogs.otlp.overrideHttpURL (not (include "vector.useLocalVector" .)) -}}
{{- fail "otelTracesAsLogs: false sends native OTLP traces, which only the in-cluster Vector accepts; unset global.vector.tracesAsLogs.otlp.overrideHttpURL and use the local Vector" -}}
{{- else if not (include "vector.nativeTracesRouted" .) -}}
{{- fail "otelTracesAsLogs: false sends native OTLP traces, which this Vector config does not route; keep otel_trace_rows, trace_rows_as_logs and traces_from_trace_rows in any Vector override, add traces_from_trace_rows to vector.tracesPipeline.inputs and to every custom component that reads traces_from_logs, and do not override Vector's sinks" -}}
{{- else if $internalIngress -}}
{{- include "vector.internalIngress.traceRows.otlp.http.url" . -}}
{{- else -}}
{{- include "vector.cluster.otlp.http.trace-rows.url" . -}}
{{- end -}}
{{- end -}}

{{- define "groundcover.sensor.config" -}}
{{- $sensorValues := .sensorValues -}}
{{- $internalIngress := dig "internalIngress" "enabled" false $sensorValues -}}
{{- $processed := "" -}}
{{- $tracesURL := "" -}}
{{- $logsURL := "" -}}
{{- $tracesAsLogs := false -}}
{{- if eq (toString $sensorValues.useProcessedEndpoints) "true" -}}
  {{- if $sensorValues.writeToObjectStorage -}}
    {{- fail "Disable writeToObjectStorage before enabling useProcessedEndpoints" -}}
  {{- end -}}
  {{- include "vector.guardPipelineBypass" (dict "vector" .Values.vector "stay" "useProcessedEndpoints: this sender must stay on Vector") -}}
  {{- if $internalIngress -}}
    {{- $processed = printf "%s/ingest/v3" (include "vector.internalIngress.url.base" .) -}}
  {{- else if .Values.global.ingress.site -}}
    {{- $processed = printf "%s/ingest/v3" (include "incloud.ingestion.http.url" .) -}}
  {{- else -}}
    {{- fail "useProcessedEndpoints requires global.ingress.site or internalIngress.enabled" -}}
  {{- end -}}
  {{- $tracesURL = printf "%s/traces" $processed -}}
  {{- $logsURL = printf "%s/logs" $processed -}}
{{- else -}}
  {{- $tracesAsLogs = include "groundcover.sensor.otelTracesAsLogs" . -}}
  {{- $tracesURL = include "groundcover.sensor.traces.otlp.http.url" . -}}
  {{- if $internalIngress -}}
    {{- $logsURL = include "vector.internalIngress.logs.otlp.http.url" . -}}
  {{- else -}}
    {{- $logsURL = include "ingestion.logs.otlp.http.url" . -}}
  {{- end -}}
{{- end -}}

# Include the deprecated configuration to make sensor log and metricate when deprecated config is used
{{ include "groundcover.sensor.config.deprecated" . }}

serviceName: {{ $sensorValues.serviceName }}
alligatorConfigurationExists: {{ or $sensorValues.alligatorConfigurationExists false }} 
healthProbe:
  enabled: {{ $sensorValues.healthProbe.enabled }}
  port: {{ $sensorValues.healthProbe.port }}
backendCheck:
  ingestionHealthURL: {{ include "ingestion.health.http.url" . | quote }}
  metricsWriteURL: {{ include "metrics-ingester.write.http.url" . | quote }}
receivers:
  {{ if $sensorValues.ingestionEnabled }}
  remotewrite:
    enabled: {{ $sensorValues.receivers.remotewrite.enabled }}
    port: {{ $sensorValues.receivers.remotewrite.port }}
    maxConcurrentInserts: {{ $sensorValues.receivers.remotewrite.maxConcurrentInserts }}
  prometheusimport:
    enabled: {{ $sensorValues.receivers.prometheusimport.enabled }}
    port: {{ $sensorValues.receivers.prometheusimport.port }}
  {{ end }}
  {{- /* The raw pprof receiver is ingestion; scraping the node's pods is collection. */}}
  {{- if or $sensorValues.ingestionEnabled $sensorValues.collectionEnabled }}
  profiles:
    maxDecodedSampleRows: {{ include "groundcover.nonNegativeInteger" (dict "path" "maxDecodedSampleRows" "value" (dig "receivers" "profiles" "maxDecodedSampleRows" 10000 $sensorValues)) | trimAll "\"" }}
    minSamplePercent: {{ include "groundcover.profileSamplePercent" (dig "receivers" "profiles" "minSamplePercent" 0.01 $sensorValues) }}
    exportBatchSize: {{ include "groundcover.nonNegativeInteger" (dict "path" "exportBatchSize" "value" (dig "receivers" "profiles" "exportBatchSize" 1000 $sensorValues)) | trimAll "\"" }}
    exportBatchBytes: {{ include "groundcover.nonNegativeInteger" (dict "path" "exportBatchBytes" "value" (dig "receivers" "profiles" "exportBatchBytes" 94371840 $sensorValues)) | trimAll "\"" }}
    {{- if $sensorValues.ingestionEnabled }}
    enabled: {{ dig "receivers" "profiles" "enabled" false $sensorValues }}
    port: {{ dig "receivers" "profiles" "port" 8028 $sensorValues }}
    maxUploadSize: {{ dig "receivers" "profiles" "maxUploadSize" 33554432 $sensorValues }}
    {{- end }}
    {{- if include "groundcover.ebpfProfiler.enabled" (dict "root" . "sensorValues" $sensorValues) }}
    ebpfProfiler:
      controlSocket: {{ include "groundcover.ebpfProfiler.controlSocket" . }}
      {{- with include "groundcover.ebpfProfiler.memoryInterval" (dict "root" . "sensorValues" $sensorValues) }}
      memoryScrapeInterval: {{ . | quote }}
      {{- end }}
    {{- end }}
    {{- if $sensorValues.collectionEnabled }}
    {{- $scrape := dig "receivers" "profiles" "scrape" dict $sensorValues }}
    scrape:
      enabled: {{ dig "enabled" false $scrape }}
      interval: {{ dig "interval" "1m" $scrape }}
      extraAnnotationPrefixes: {{- dig "extraAnnotationPrefixes" list $scrape | toYaml | nindent 8 }}
      defaultPort: {{ dig "defaultPort" 0 $scrape }}
    {{- end }}
  {{- end }}
  {{ if $sensorValues.collectionEnabled }}
  metricsscraper:
    enabled: {{ $sensorValues.receivers.metricsscraper.enabled }}
    maxScrapeSize: {{ $sensorValues.receivers.metricsscraper.maxScrapeSize }}
    enableTCP6: {{ $sensorValues.receivers.metricsscraper.enableTCP6 }}
  {{ end }}
  {{- if $sensorValues.rum }}
  rum:
    sourceMaps:
      enabled: {{ $sensorValues.rum.sourceMaps.enabled }}
      port: {{ $sensorValues.rum.sourceMaps.port }}
      provider: {{ $sensorValues.rum.sourceMaps.provider }}
      bucket: {{ $sensorValues.rum.sourceMaps.bucket }}
      region: {{ $sensorValues.rum.sourceMaps.region }}
      storageAccount: {{ $sensorValues.rum.sourceMaps.storageAccount }}
      maxUploadSize: {{ $sensorValues.rum.sourceMaps.maxUploadSize }}
      symbols:
        assetPath: {{ $sensorValues.rum.sourceMaps.assetPath }}
        sourceMapCache:
          capacity: {{ $sensorValues.rum.sourceMaps.cacheCapacity }}
          ttl: {{ $sensorValues.rum.sourceMaps.cacheTTL }}
          notFoundCooldown: {{ $sensorValues.rum.sourceMaps.notFoundCooldown }}
        stackTraceCache:
          capacity: {{ $sensorValues.rum.sourceMaps.stackTraceCacheCapacity }}
          ttl: {{ $sensorValues.rum.sourceMaps.stackTraceCacheTTL }}
  {{- end }}
exporters:
  remotewrite:
    url: {{ if $sensorValues.exporters.remotewrite.url }}{{ tpl $sensorValues.exporters.remotewrite.url . }}{{ else }}{{ include "metrics-ingester.write.http.url" . }}{{ end }}
    usePrometheusCompatibleNaming: {{ $sensorValues.exporters.remotewrite.usePrometheusCompatibleNaming }}
    enableTCP6: {{ $sensorValues.exporters.remotewrite.enableTCP6 | default false }}
    tlsSkipVerify: {{ $sensorValues.exporters.remotewrite.tlsSkipVerify }}
    tlsCertFile: {{ $sensorValues.exporters.remotewrite.tlsCertFile | default "" | quote }}
    tlsKeyFile: {{ $sensorValues.exporters.remotewrite.tlsKeyFile | default "" | quote }}
    tlsCAFile: {{ $sensorValues.exporters.remotewrite.tlsCAFile | default "" | quote }}
    maxDiskUsagePerURL: {{ $sensorValues.exporters.remotewrite.maxDiskUsagePerURL }}
    tmpDataPath: {{ $sensorValues.exporters.remotewrite.tmpDataPath }}
    numberOfConcurrentQueues: {{ $sensorValues.exporters.remotewrite.numberOfConcurrentQueues }}
    forcePrometheusProtocol: {{ $sensorValues.exporters.remotewrite.forcePrometheusProtocol }}
    memoryAllowedBytes: {{ $sensorValues.exporters.remotewrite.memoryAllowedBytes }}
    maxBlockSize: {{ $sensorValues.exporters.remotewrite.maxBlockSize }}
pipelines:
  metrics:
    enricherEnabled: {{ $sensorValues.pipelines.metrics.enricherEnabled }}
    {{- if $sensorValues.pipelines.metrics.additionalMetricLabels }}
    additionalMetricLabels: {{ toYaml $sensorValues.pipelines.metrics.additionalMetricLabels | nindent 6 }}
    {{- end }}
    {{- if $sensorValues.pipelines.metrics.aggregation }}
    aggregation:
      enabled: {{ $sensorValues.pipelines.metrics.aggregation.enabled }}
      {{- with $sensorValues.pipelines.metrics.aggregation.labelsCleanupWindow }}
      labelsCleanupWindow: {{ . }}
      {{- end }}
      {{- if $sensorValues.pipelines.metrics.aggregation.configuration }}
      configuration:
        dedupInterval: {{ $sensorValues.pipelines.metrics.aggregation.configuration.dedupInterval }}
        dropInput: {{ $sensorValues.pipelines.metrics.aggregation.configuration.dropInput }}
        {{- if $sensorValues.pipelines.metrics.aggregation.configuration.dropInputLabels }}
        dropInputLabels: {{ toYaml $sensorValues.pipelines.metrics.aggregation.configuration.dropInputLabels | nindent 10 }}
        {{- end }}
        ignoreOldSamples: {{ $sensorValues.pipelines.metrics.aggregation.configuration.ignoreOldSamples }}
        ignoreFirstIntervals: {{ $sensorValues.pipelines.metrics.aggregation.configuration.ignoreFirstIntervals }}
        keepInput: {{ $sensorValues.pipelines.metrics.aggregation.configuration.keepInput }}
        enableWindows: {{ $sensorValues.pipelines.metrics.aggregation.configuration.enableWindows }}
        noAlignFlushToInterval: {{ $sensorValues.pipelines.metrics.aggregation.configuration.noAlignFlushToInterval }}
        flushOnShutdown: {{ $sensorValues.pipelines.metrics.aggregation.configuration.flushOnShutdown }}
        content: {{ $sensorValues.pipelines.metrics.aggregation.configuration.content | quote }}
      {{- end }}
    {{- end }}
    {{- if $sensorValues.pipelines.metrics.relabeling }}
    relabeling:
      enabled: {{ $sensorValues.pipelines.metrics.relabeling.enabled }}
      {{- if $sensorValues.pipelines.metrics.relabeling.configuration }}
      configuration:
        {{- $sensorValues.pipelines.metrics.relabeling.configuration | toYaml | nindent 8 }}
      {{- end }}
    {{- end }}
    {{- if $sensorValues.pipelines.metrics.summary }}
    summary:
      shards: {{ $sensorValues.pipelines.metrics.summary.shards }}
      writer:
        url: {{ tpl $sensorValues.pipelines.metrics.summary.writer.url . }}
        compress: {{ $sensorValues.pipelines.metrics.summary.writer.compress }}
        tlsSkipVerify: {{ $sensorValues.pipelines.metrics.summary.writer.tlsSkipVerify }}
        maxRetries: {{ $sensorValues.pipelines.metrics.summary.writer.maxRetries }}
        maxDelay: {{ $sensorValues.pipelines.metrics.summary.writer.maxDelay }}
        baseDelay: {{ $sensorValues.pipelines.metrics.summary.writer.baseDelay }}
      rotator:
        handleSummaryTimeout: {{ $sensorValues.pipelines.metrics.summary.rotator.handleSummaryTimeout }}
        interval: {{ $sensorValues.pipelines.metrics.summary.rotator.interval }}
        maximumInitialJitter: {{ $sensorValues.pipelines.metrics.summary.rotator.maximumInitialJitter }}
        cache:
          numWindows: {{ $sensorValues.pipelines.metrics.summary.rotator.cache.numWindows }}
          rollInterval: {{ $sensorValues.pipelines.metrics.summary.rotator.cache.rollInterval }}
          capacity: {{ $sensorValues.pipelines.metrics.summary.rotator.cache.capacity }}
          jitterLambda: {{ $sensorValues.pipelines.metrics.summary.rotator.cache.jitterLambda }}
        budget:
          initialBudget: {{ $sensorValues.pipelines.metrics.summary.rotator.budget.initialBudget }}
          multiplicativeDecrease: {{ $sensorValues.pipelines.metrics.summary.rotator.budget.multiplicativeDecrease }}
          additiveIncrease: {{ $sensorValues.pipelines.metrics.summary.rotator.budget.additiveIncrease }}
          minBudget: {{ $sensorValues.pipelines.metrics.summary.rotator.budget.minBudget }}
          maxBudget: {{ $sensorValues.pipelines.metrics.summary.rotator.budget.maxBudget }}
          highUtilization: {{ $sensorValues.pipelines.metrics.summary.rotator.budget.highUtilization }}
          lowUtilization: {{ $sensorValues.pipelines.metrics.summary.rotator.budget.lowUtilization }}
      ingestionMeasurements:
        enabled: {{ dig "ingestionMeasurements" "enabled" false $sensorValues.pipelines.metrics.summary }}
        flushInterval: {{ dig "ingestionMeasurements" "flushInterval" "1m" $sensorValues.pipelines.metrics.summary }}
    {{- end }}
startuptimeout: 120s
{{ if $sensorValues.collectionEnabled }}
productchansize: 512
pushsummaries: true
enablelegacyapmmetrics: {{ $sensorValues.enableLegacyApmMetrics }}
productmetricsflushmintotalcounter:
  http: 1
  redis: 1
  amqp: 1
  sql: 1
  kafka: 1
  dns: 1
  sip: 1
  grpc: 1
  mongodb: 1
  node_info: 1
  container_crash: 1
  container_info: 1
  container_state: 1
  container_oomkill: 1
  pvc_info: 1

httphandler:
  samplesthreshold: {{ include "groundcover.nonNegativeInteger" (dict "path" "agent.sensor.httphandler.samplesThreshold" "value" (dig "httphandler" "samplesThreshold" 10 $sensorValues)) | trimAll "\"" }}
  {{- with (dig "httphandler" "sampleFlushInterval" "" $sensorValues) }}
  sampleFlushInterval: {{ . | quote }}
  {{- end }}
  {{- with (dig "httphandler" "sampleMaxInFlight" 0 $sensorValues) }}
  sampleMaxInFlight: {{ . }}
  {{- end }}
  issuesthreshold: 10
  sampling:
    samplingmode: 1 # DefaultSample
    samplingLimitMaxQueue: 0
    samplingLimitAgeOut: 0s
  {{ if and $sensorValues.httphandler $sensorValues.httphandler.truncationConfig }}
  truncationConfig:
    enabled: {{ coalesce $sensorValues.noPayloadsMode $sensorValues.httphandler.truncationConfig.enabled }}
    payloadSizeLimit: {{ ternary 0 $sensorValues.httphandler.truncationConfig.payloadSizeLimit $sensorValues.noPayloadsMode }}
  {{ end }}
  {{ if and $sensorValues.httphandler $sensorValues.httphandler.obfuscationConfig }}
  obfuscationConfig:
    {{ if and $sensorValues.httphandler $sensorValues.httphandler.obfuscationConfig.keyValueConfig }}
    keyValueConfig:
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.httphandler.obfuscationConfig.keyValueConfig.enabled }}
      caseSensitive: {{ $sensorValues.httphandler.obfuscationConfig.keyValueConfig.caseSensitive }}
      mode: {{ $sensorValues.httphandler.obfuscationConfig.keyValueConfig.mode }} 
      specificKeys: {{ $sensorValues.httphandler.obfuscationConfig.keyValueConfig.specificKeys | toJson }}
    {{ end }}
    {{ if and $sensorValues.httphandler $sensorValues.httphandler.obfuscationConfig.unstructuredConfig }}
    unstructuredConfig: 
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.httphandler.obfuscationConfig.unstructuredConfig.enabled }}
    {{ end }}
  {{ end }}
  interval: 30s
  summarizerActiveTtl: 45s
  aggregationCacheSize: 4096
  includeHostInAPMMetrics: {{ (default dict $sensorValues.httphandler).includeHostInAPMMetrics | default false }}

grpchandler:
  samplesthreshold: 10
  issuesthreshold: 10
  sampling:
    samplingmode: 1 # DefaultSample
    samplingLimitMaxQueue: 0
    samplingLimitAgeOut: 0s
  {{ if and $sensorValues.grpchandler $sensorValues.grpchandler.truncationConfig }}
  truncationConfig:
    enabled: {{ coalesce $sensorValues.noPayloadsMode $sensorValues.grpchandler.truncationConfig.enabled }}
    payloadSizeLimit: {{ ternary 0 $sensorValues.grpchandler.truncationConfig.payloadSizeLimit $sensorValues.noPayloadsMode }}
  {{ end }}
  {{ if and $sensorValues.grpchandler $sensorValues.grpchandler.obfuscationConfig }}
  obfuscationConfig:
    {{ if and $sensorValues.grpchandler $sensorValues.grpchandler.obfuscationConfig.keyValueConfig }}
    keyValueConfig:
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.grpchandler.obfuscationConfig.keyValueConfig.enabled }}
      caseSensitive: {{ $sensorValues.grpchandler.obfuscationConfig.keyValueConfig.caseSensitive }}
      mode: {{ $sensorValues.grpchandler.obfuscationConfig.keyValueConfig.mode }}
      specificKeys: {{ $sensorValues.grpchandler.obfuscationConfig.keyValueConfig.specificKeys | toJson }}
    {{ end }}
    {{ if and $sensorValues.grpchandler $sensorValues.grpchandler.obfuscationConfig.unstructuredConfig }}
    unstructuredConfig: 
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.grpchandler.obfuscationConfig.unstructuredConfig.enabled }}
    {{ end }}
  {{ end }}
  interval: 30s
  summarizerActiveTtl: 45s
  aggregationCacheSize: 4096

redishandler:
  samplesthreshold: 10
  issuesthreshold: 10
  sampling:
    samplingmode: 1 # DefaultSample
    samplingLimitMaxQueue: 0
    samplingLimitAgeOut: 0s
  {{ if and $sensorValues.redishandler $sensorValues.redishandler.truncationConfig }}
  truncationConfig:
    enabled: {{ coalesce $sensorValues.noPayloadsMode $sensorValues.redishandler.truncationConfig.enabled }}
    payloadSizeLimit: {{ ternary 0 $sensorValues.redishandler.truncationConfig.payloadSizeLimit $sensorValues.noPayloadsMode }}
  {{ end }}
  {{ if and $sensorValues.redishandler $sensorValues.redishandler.obfuscationConfig }}
  obfuscationConfig:
    {{ if and $sensorValues.redishandler $sensorValues.redishandler.obfuscationConfig.keyValueConfig }}
    keyValueConfig:
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.redishandler.obfuscationConfig.keyValueConfig.enabled }}
      caseSensitive: {{ $sensorValues.redishandler.obfuscationConfig.keyValueConfig.caseSensitive }}
      mode: {{ $sensorValues.redishandler.obfuscationConfig.keyValueConfig.mode }} 
      specificKeys: {{ $sensorValues.redishandler.obfuscationConfig.keyValueConfig.specificKeys | toJson }}
    {{ end }}
    {{ if and $sensorValues.redishandler $sensorValues.redishandler.obfuscationConfig.unstructuredConfig }}
    unstructuredConfig: 
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.redishandler.obfuscationConfig.unstructuredConfig.enabled }}
    {{ end }}
  {{ end }}
  interval: 30s
  summarizerActiveTtl: 45s
  aggregationCacheSize: 4096
  obfuscateSensitiveValues: {{ $sensorValues.redishandler.obfuscateSensitiveValues }}

amqphandler:
  samplesthreshold: 10
  issuesthreshold: 10
  sampling:
    samplingmode: 1 # DefaultSample
    samplingLimitMaxQueue: 0
    samplingLimitAgeOut: 0s
  {{ if and $sensorValues.amqphandler $sensorValues.amqphandler.truncationConfig }}
  truncationConfig:
    enabled: {{ coalesce $sensorValues.noPayloadsMode $sensorValues.amqphandler.truncationConfig.enabled }}
    payloadSizeLimit: {{ ternary 0 $sensorValues.amqphandler.truncationConfig.payloadSizeLimit $sensorValues.noPayloadsMode }}
  {{ end }}
  {{ if and $sensorValues.amqphandler $sensorValues.amqphandler.obfuscationConfig }}
  obfuscationConfig:
    {{ if and $sensorValues.amqphandler $sensorValues.amqphandler.obfuscationConfig.keyValueConfig }}
    keyValueConfig:
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.amqphandler.obfuscationConfig.keyValueConfig.enabled }}
      caseSensitive: {{ $sensorValues.amqphandler.obfuscationConfig.keyValueConfig.caseSensitive }}
      mode: {{ $sensorValues.amqphandler.obfuscationConfig.keyValueConfig.mode }} 
      specificKeys: {{ $sensorValues.amqphandler.obfuscationConfig.keyValueConfig.specificKeys | toJson }}
    {{ end }}
    {{ if and $sensorValues.amqphandler $sensorValues.amqphandler.obfuscationConfig.unstructuredConfig }}
    unstructuredConfig: 
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.amqphandler.obfuscationConfig.unstructuredConfig.enabled }}
    {{ end }}
  {{ end }}
  interval: 30s
  summarizerActiveTtl: 45s
  aggregationCacheSize: 4096

sqlhandler:
  samplesthreshold: 10
  issuesthreshold: 10
  sampling:
    samplingmode: 1 # DefaultSample
    samplingLimitMaxQueue: 0
    samplingLimitAgeOut: 0s
  {{ if and $sensorValues.sqlhandler $sensorValues.sqlhandler.truncationConfig }}
  truncationConfig:
    enabled: {{ coalesce $sensorValues.noPayloadsMode $sensorValues.sqlhandler.truncationConfig.enabled }}
    payloadSizeLimit: {{ ternary 0 $sensorValues.sqlhandler.truncationConfig.payloadSizeLimit $sensorValues.noPayloadsMode }}
  {{ end }}
  {{ if and $sensorValues.sqlhandler $sensorValues.sqlhandler.obfuscationConfig }}
  obfuscationConfig:
    {{ if and $sensorValues.sqlhandler $sensorValues.sqlhandler.obfuscationConfig.keyValueConfig }}
    keyValueConfig:
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.sqlhandler.obfuscationConfig.keyValueConfig.enabled }}
      caseSensitive: {{ $sensorValues.sqlhandler.obfuscationConfig.keyValueConfig.caseSensitive }}
      mode: {{ $sensorValues.sqlhandler.obfuscationConfig.keyValueConfig.mode }} 
      specificKeys: {{ $sensorValues.sqlhandler.obfuscationConfig.keyValueConfig.specificKeys | toJson }}
    {{ end }}
    {{ if and $sensorValues.sqlhandler $sensorValues.sqlhandler.obfuscationConfig.unstructuredConfig }}
    unstructuredConfig: 
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.sqlhandler.obfuscationConfig.unstructuredConfig.enabled }}
    {{ end }}
  {{ end }}
  interval: 30s
  summarizerActiveTtl: 45s
  aggregationCacheSize: 4096

kafkahandler:
  samplesthreshold: 10
  issuesthreshold: 10
  sampling:
    samplingmode: 1 # DefaultSample
    samplingLimitMaxQueue: 10
    samplingLimitAgeOut: 1s
  {{ if and $sensorValues.kafkahandler $sensorValues.kafkahandler.truncationConfig }}
  truncationConfig:
    enabled: {{ coalesce $sensorValues.noPayloadsMode $sensorValues.kafkahandler.truncationConfig.enabled }}
    payloadSizeLimit: {{ ternary 0 $sensorValues.kafkahandler.truncationConfig.payloadSizeLimit $sensorValues.noPayloadsMode }}
  {{ end }}
  {{ if and $sensorValues.kafkahandler $sensorValues.kafkahandler.obfuscationConfig }}
  obfuscationConfig:
    {{ if and $sensorValues.kafkahandler $sensorValues.kafkahandler.obfuscationConfig.keyValueConfig }}
    keyValueConfig:
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.kafkahandler.obfuscationConfig.keyValueConfig.enabled }}
      caseSensitive: {{ $sensorValues.kafkahandler.obfuscationConfig.keyValueConfig.caseSensitive }}
      mode: {{ $sensorValues.kafkahandler.obfuscationConfig.keyValueConfig.mode }} 
      specificKeys: {{ $sensorValues.kafkahandler.obfuscationConfig.keyValueConfig.specificKeys | toJson }}
    {{ end }}
    {{ if and $sensorValues.kafkahandler $sensorValues.kafkahandler.obfuscationConfig.unstructuredConfig }}
    unstructuredConfig: 
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.kafkahandler.obfuscationConfig.unstructuredConfig.enabled }}
    {{ end }}
  {{ end }}
  interval: 30s
  summarizerActiveTtl: 45s
  aggregationCacheSize: 4096

dnshandler:
  samplesthreshold: 10
  issuesthreshold: 10
  sampling:
    samplingmode: 1 # DefaultSample
    samplingLimitMaxQueue: 10
    samplingLimitAgeOut: 1s
  {{ if and $sensorValues.dnshandler $sensorValues.dnshandler.truncationConfig }}
  truncationConfig:
    enabled: {{ coalesce $sensorValues.noPayloadsMode $sensorValues.dnshandler.truncationConfig.enabled }}
    payloadSizeLimit: {{ ternary 0 $sensorValues.dnshandler.truncationConfig.payloadSizeLimit $sensorValues.noPayloadsMode }}
  {{ end }}
  {{ if and $sensorValues.dnshandler $sensorValues.dnshandler.obfuscationConfig }}
  obfuscationConfig:
    {{ if and $sensorValues.dnshandler $sensorValues.dnshandler.obfuscationConfig.keyValueConfig }}
    keyValueConfig:
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.dnshandler.obfuscationConfig.keyValueConfig.enabled }}
      caseSensitive: {{ $sensorValues.dnshandler.obfuscationConfig.keyValueConfig.caseSensitive }}
      mode: {{ $sensorValues.dnshandler.obfuscationConfig.keyValueConfig.mode }} 
      specificKeys: {{ $sensorValues.dnshandler.obfuscationConfig.keyValueConfig.specificKeys | toJson }}
    {{ end }}
    {{ if and $sensorValues.dnshandler $sensorValues.dnshandler.obfuscationConfig.unstructuredConfig }}
    unstructuredConfig: 
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.dnshandler.obfuscationConfig.unstructuredConfig.enabled }}
    {{ end }}
  {{ end }}
  interval: 30s
  summarizerActiveTtl: 45s
  aggregationCacheSize: 300

siphandler:
  samplesthreshold: 10
  issuesthreshold: 10
  sampling:
    samplingmode: 1 # DefaultSample
    samplingLimitMaxQueue: 10
    samplingLimitAgeOut: 1s
  interval: 30s
  summarizerActiveTtl: 45s
  aggregationCacheSize: 300

mongodbhandler:
  samplesthreshold: 10
  issuesthreshold: 10
  sampling:
    samplingmode: 1 # DefaultSample
    samplingLimitMaxQueue: 0
    samplingLimitAgeOut: 0s
  {{ if and $sensorValues.mongodbhandler $sensorValues.mongodbhandler.truncationConfig }}
  truncationConfig:
    enabled: {{ coalesce $sensorValues.noPayloadsMode $sensorValues.mongodbhandler.truncationConfig.enabled }}
    payloadSizeLimit: {{ ternary 0 $sensorValues.mongodbhandler.truncationConfig.payloadSizeLimit $sensorValues.noPayloadsMode }}
  {{ end }}
  {{ if and $sensorValues.mongodbhandler $sensorValues.mongodbhandler.obfuscationConfig }}
  obfuscationConfig:
    {{ if and $sensorValues.mongodbhandler $sensorValues.mongodbhandler.obfuscationConfig.keyValueConfig }}
    keyValueConfig:
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.mongodbhandler.obfuscationConfig.keyValueConfig.enabled }}
      caseSensitive: {{ $sensorValues.mongodbhandler.obfuscationConfig.keyValueConfig.caseSensitive }}
      mode: {{ $sensorValues.mongodbhandler.obfuscationConfig.keyValueConfig.mode }} 
      specificKeys: {{ $sensorValues.mongodbhandler.obfuscationConfig.keyValueConfig.specificKeys | toJson }}
    {{ end }}
    {{ if and $sensorValues.mongodbhandler $sensorValues.mongodbhandler.obfuscationConfig.unstructuredConfig }}
    unstructuredConfig: 
      enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.mongodbhandler.obfuscationConfig.unstructuredConfig.enabled }}
    {{ end }}
  {{ end }}
  interval: 30s
  summarizerActiveTtl: 45s
  aggregationCacheSize: 4096

containerInfoHandler:
  samplesthreshold: 10
  issuesthreshold: 10
  sampling:
    samplingmode: 0 # DontSample
    samplingLimitMaxQueue: 0
    samplingLimitAgeOut: 0s
  interval: 30s
  summarizerActiveTtl: 45s
  aggregationCacheSize: 4096

pvcIoHandler:
  sampling:
    samplingmode: 0 # DontSample
  interval: 10s
  summarizerActiveTtl: 90s
  aggregationCacheSize: 4096

l4MetricsHandler:
  sampling:
    samplingmode: 0 # DontSample
  interval: 10s
  summarizerActiveTtl: 90s
  aggregationCacheSize: 10240

containerStateHandler:
  samplesthreshold: 10
  issuesthreshold: 10
  sampling:
    samplingmode: 0 # DontSample
    samplingLimitMaxQueue: 0
    samplingLimitAgeOut: 0s
  interval: 30s
  summarizerActiveTtl: 45s
  aggregationCacheSize: 4096

containercrashhandler:
  sampling:
    samplingmode: 0 # DontSample
  interval: 30s
  summarizerActiveTtl: 0
  aggregationCacheSize: 1024

pvcinfohandler:
  samplesthreshold: 20
  issuesthreshold: 20
  sampling:
    samplingmode: 0 # DontSample
    samplingLimitMaxQueue: 0
    samplingLimitAgeOut: 0s
  interval: 1m0s
  summarizerActiveTtl: 45s
  aggregationCacheSize: 1024

pidcache:
  expiration: 5m
  purge: 20s
{{ end }}

cluster:
  maxhosts: {{ $sensorValues.clusteringMaxHosts | default 0 | int }}
  maxchildrens: 40
  childcountruleoverrides: {{ toJson $sensorValues.childcountruleoverrides }}
  pinnedpaths: {{ toJson ($sensorValues.clusteringPinnedPaths | default list) }}

loglevel: 4 # INFO
{{- with $sensorValues.logRateLimit }}
logRateLimit: {{- toYaml . | nindent 2 }}
{{- end }}

{{ if $sensorValues.collectionEnabled }}
isk8s: {{.Values.isk8s }}
{{ end }}

allowedportspercontainer: 20
{{ if $sensorValues.collectionEnabled }}
k8smetricsfetcher:
  fetchinterval: 15s
  requesttimeout: 10s
  fetchKubeletInfraMetrics: {{ .Values.fetchKubeletInfraMetrics }}
{{ end }}

globallimiter:
  maxqueue: 20
  ageout: 100ms
  sampleeverything: false

watchOnlyLocalNode: {{ $sensorValues.watchOnlyLocalNode }}
resolveRemoteFromEndpoint: {{ $sensorValues.resolveRemoteFromEndpoint }}
filterPodLabelsAndAnnotations: {{ $sensorValues.filterPodLabelsAndAnnotations | default false }}
cloudMetadata:
  enabled: {{ dig "cloudMetadata" "enabled" true $sensorValues }}
{{ if $sensorValues.collectionEnabled }}
floraEnabled: true
{{ end }}
collectionEnabled: {{ $sensorValues.collectionEnabled }}
ingestionEnabled: {{ $sensorValues.ingestionEnabled }}
runningNamespace: ""
{{ if $sensorValues.collectionEnabled }}
shouldDropRunningNamespaces: {{ include "groundcover.shouldDropRunningNamespaces" . }}
tracesNamespaceFilters: {{ toYaml .Values.tracesNamespaceFilters | nindent 2 }}
tracesWorkloadFilters: {{ toYaml .Values.tracesWorkloadFilters | nindent 2 }}
{{- if .Values.global.labelEnrichment }}
LabelEnrichment: {{ toYaml .Values.global.labelEnrichment | nindent 2 }}
{{- end }}
{{- if .Values.global.obfuscationConfig }}
ObfuscationConfig: {{ toYaml .Values.global.obfuscationConfig | nindent 2 }}
{{- end }}
tracesContainerFilters: {{ toYaml .Values.tracesContainerFilters | nindent 2 }}
nodelabels: {{ toYaml $sensorValues.nodelabels | nindent 2 }}
{{- if .Values.global.metricLabels }}
MetricLabels:
{{- .Values.global.metricLabels | toYaml | nindent 2 }}
{{- end }}
contentTypesToDrop: {{ toYaml $sensorValues.contentTypesToDrop | nindent 2 }}
contentTypesWithoutClustering: {{ toYaml $sensorValues.contentTypesWithoutClustering | nindent 2 }}
hostHeadersToDrop: {{ toYaml $sensorValues.hostHeadersToDrop | nindent 2 }}
headersForceSampling: {{ toYaml $sensorValues.headersForceSampling | nindent 2 }}
forceSamplingByProductType: {{ toYaml $sensorValues.forceSamplingByProductType | nindent 2 }}
customEntityTags: {{ toYaml $sensorValues.customEntityTags | nindent 2 }}
sendKubeletInfraMetrics: {{ .Values.sendKubeletInfraMetrics }}
{{ end }}

{{ if $sensorValues.ingestionEnabled }}
apmIngestor:
  tracesOtlpEndpoint:
    endpoint: {{ $tracesURL }}
    compression: {{ .Values.global.ingestion.otlpCompression | default "gzip" }}
    insecureSkipVerify: {{ .Values.global.ingestion.tls_skip_verify }}
    writeTimeout: 10s
    batchSize: 100
    flushInterval: 30s
    tlsCertFile: {{ .Values.global.ingestion.tlsCertFile | default "" | quote }}
    tlsKeyFile: {{ .Values.global.ingestion.tlsKeyFile | default "" | quote }}
    tlsCAFile: {{ .Values.global.ingestion.tlsCAFile | default "" | quote }}
    maxSpansPerMarshal: {{ $sensorValues.apmIngestor.tracesOtlpEndpoint.maxSpansPerMarshal }}
    maxIdleConns: {{ dig "apmIngestor" "otlpConnectionPool" "maxIdleConns" 0 $sensorValues }}
    maxIdleConnsPerHost: {{ dig "apmIngestor" "otlpConnectionPool" "maxIdleConnsPerHost" 0 $sensorValues }}
    idleConnTimeout: {{ dig "apmIngestor" "otlpConnectionPool" "idleConnTimeout" "0s" $sensorValues }}
    batchSendQueuePodMemoryPercentage: {{ include "groundcover.nonNegativeInteger" (dict "path" "batchSendQueuePodMemoryPercentage" "value" (dig "apmIngestor" "tracesOtlpEndpoint" "batchSendQueuePodMemoryPercentage" 0 $sensorValues)) }}
    batchSendQueueWorkerCount: {{ dig "apmIngestor" "tracesOtlpEndpoint" "batchSendQueueWorkerCount" 0 $sensorValues }}
    batchSendQueueMaxSize: {{ dig "apmIngestor" "tracesOtlpEndpoint" "batchSendQueueMaxSize" 0 $sensorValues }}
    {{- $traceQueueMaxBytes := dig "apmIngestor" "tracesOtlpEndpoint" "batchSendQueueMaxBytes" 0 $sensorValues }}
    {{- if eq (toString $traceQueueMaxBytes) "-1" }}
    batchSendQueueMaxBytes: "-1"
    {{- else }}
    batchSendQueueMaxBytes: {{ include "groundcover.nonNegativeInteger" (dict "path" "batchSendQueueMaxBytes" "value" $traceQueueMaxBytes) }}
    {{- end }}
    {{- with dig "apmIngestor" "tracesOtlpEndpoint" "backoffConfig" nil $sensorValues }}
    backoffConfig: {{ toYaml . | nindent 6 }}
    {{- end }}
  logsOtlpEndpoint:
    endpoint: {{ $logsURL }}
    compression: {{ .Values.global.ingestion.otlpCompression | default "gzip" }}
    insecureSkipVerify: {{ .Values.global.ingestion.tls_skip_verify }}
    writeTimeout: 10s
    batchSize: 100
    flushInterval: 30s
    tlsCertFile: {{ .Values.global.ingestion.tlsCertFile | default "" | quote }}
    tlsKeyFile: {{ .Values.global.ingestion.tlsKeyFile | default "" | quote }}
    tlsCAFile: {{ .Values.global.ingestion.tlsCAFile | default "" | quote }}
    maxIdleConns: {{ dig "apmIngestor" "otlpConnectionPool" "maxIdleConns" 0 $sensorValues }}
    maxIdleConnsPerHost: {{ dig "apmIngestor" "otlpConnectionPool" "maxIdleConnsPerHost" 0 $sensorValues }}
    idleConnTimeout: {{ dig "apmIngestor" "otlpConnectionPool" "idleConnTimeout" "0s" $sensorValues }}
  measurements:
    enabled: {{ dig "apmIngestor" "measurements" "enabled" false $sensorValues }}
    flushInterval: {{ dig "apmIngestor" "measurements" "flushInterval" "30s" $sensorValues }}
    allowedSources: {{ dig "apmIngestor" "measurements" "allowedSources" (list "opentelemetry" "Datadog" "grafana-alloy") $sensorValues | toJson }}
  dataDog:
    enabled: {{ $sensorValues.apmIngestor.dataDog.enabled }}
    tracesPort: {{ $sensorValues.apmIngestor.dataDog.tracesPort }}
    samplingRatio: {{ $sensorValues.apmIngestor.dataDog.samplingRatio }}
    sampleBeforeOttl: {{ $sensorValues.apmIngestor.dataDog.sampleBeforeOttl | default false }}
    handleTraces: {{ $sensorValues.apmIngestor.dataDog.handleTraces }}
    handleStats: {{ $sensorValues.apmIngestor.dataDog.handleStats }}
    handleSeries: {{ $sensorValues.apmIngestor.dataDog.handleSeries }}
    handleSketches: {{ $sensorValues.apmIngestor.dataDog.handleSketches }}
    handleLogs: {{ $sensorValues.apmIngestor.dataDog.handleLogs }}
    innerPort: {{ dig "apmIngestor" "dataDog" "innerPort" 0 $sensorValues }}
    envFilterValues: {{ $sensorValues.apmIngestor.dataDog.envFilterValues | default list | toJson }}
    statsCacheTTL: {{ $sensorValues.apmIngestor.dataDog.statsCacheTTL | default "5m" }}
    stats:
      createMetrics: {{ dig "apmIngestor" "dataDog" "stats" "createMetrics" true $sensorValues }}
      createMeasurements: {{ dig "apmIngestor" "dataDog" "stats" "createMeasurements" false $sensorValues }}
  otel:
    direct:
      enabled: {{ $sensorValues.apmIngestor.otel.direct.enabled }}
      {{- if $sensorValues.apmIngestor.otel.direct.resourceProcessor }}
      resourceProcessor:
{{ toYaml $sensorValues.apmIngestor.otel.direct.resourceProcessor | indent 8 }}
      {{- end }}
      samplingRatio: {{ $sensorValues.apmIngestor.otel.direct.samplingRatio }}
      maxConcurrentRequests: {{ include "groundcover.nonNegativeInteger" (dict "path" "maxConcurrentRequests" "value" (dig "apmIngestor" "otel" "direct" "maxConcurrentRequests" 0 $sensorValues)) }}
      {{- $syncLogExport := dig "logs" "pipeline" "parallelProcessing" "enabled" false $sensorValues }}
      maxConcurrentLogExports: {{ include "groundcover.nonNegativeInteger" (dict "path" "maxConcurrentLogExports" "value" (ternary (dig "apmIngestor" "otel" "direct" "maxConcurrentLogExports" 0 $sensorValues) 0 $syncLogExport)) }}
      maxLogRecordsInFlight: {{ include "groundcover.nonNegativeInteger" (dict "path" "maxLogRecordsInFlight" "value" (ternary (dig "apmIngestor" "otel" "direct" "maxLogRecordsInFlight" 0 $sensorValues) 0 $syncLogExport)) }}
      syncLogExport: {{ $syncLogExport }}
      maxConcurrentTraceExportBytes: {{ include "groundcover.nonNegativeInteger" (dict "path" "maxConcurrentTraceExportBytes" "value" ($sensorValues.apmIngestor.otel.direct.maxConcurrentTraceExportBytes | default 0)) }}
      maxConcurrentTraceExportPodMemoryPercentage: {{ include "groundcover.nonNegativeInteger" (dict "path" "maxConcurrentTraceExportPodMemoryPercentage" "value" ($sensorValues.apmIngestor.otel.direct.maxConcurrentTraceExportPodMemoryPercentage | default 0)) }}
      maxConcurrentLogExportBytes: {{ include "groundcover.nonNegativeInteger" (dict "path" "maxConcurrentLogExportBytes" "value" ($sensorValues.apmIngestor.otel.direct.maxConcurrentLogExportBytes | default 0)) }}
      maxConcurrentLogExportPodMemoryPercentage: {{ include "groundcover.nonNegativeInteger" (dict "path" "maxConcurrentLogExportPodMemoryPercentage" "value" ($sensorValues.apmIngestor.otel.direct.maxConcurrentLogExportPodMemoryPercentage | default 0)) }}
      maxConcurrentMetricExportBytes: {{ include "groundcover.nonNegativeInteger" (dict "path" "maxConcurrentMetricExportBytes" "value" ($sensorValues.apmIngestor.otel.direct.maxConcurrentMetricExportBytes | default 0)) }}
      maxConcurrentMetricExportPodMemoryPercentage: {{ include "groundcover.nonNegativeInteger" (dict "path" "maxConcurrentMetricExportPodMemoryPercentage" "value" ($sensorValues.apmIngestor.otel.direct.maxConcurrentMetricExportPodMemoryPercentage | default 0)) }}
      exportAcquireWait: {{ $sensorValues.apmIngestor.otel.direct.exportAcquireWait | default "0s" }}
      zipkin:
        enabled: {{ $sensorValues.apmIngestor.otel.direct.zipkin.enabled }}
        port: {{ $sensorValues.apmIngestor.otel.direct.zipkin.port }}
      otlp:
        enabled: {{ $sensorValues.apmIngestor.otel.direct.otlp.enabled }}
        grpcPort: {{ $sensorValues.apmIngestor.otel.direct.otlp.grpcPort }}
        httpPort: {{ $sensorValues.apmIngestor.otel.direct.otlp.httpPort }}
        maxRecvMsgSizeMiB: {{ $sensorValues.apmIngestor.otel.direct.otlp.maxRecvMsgSizeMiB }}
      jaeger:
        enabled: {{ $sensorValues.apmIngestor.otel.direct.jaeger.enabled }}
        grpcPort: {{ $sensorValues.apmIngestor.otel.direct.jaeger.grpcPort }}
        thriftHttpPort: {{ $sensorValues.apmIngestor.otel.direct.jaeger.thriftHttpPort }}
        thriftBinaryPort: {{ $sensorValues.apmIngestor.otel.direct.jaeger.thriftBinaryPort }}
        thriftCompactPort: {{ $sensorValues.apmIngestor.otel.direct.jaeger.thriftCompactPort }}
      httpjson:
        enabled: {{ $sensorValues.apmIngestor.otel.direct.httpjson.enabled }}
        port: {{ $sensorValues.apmIngestor.otel.direct.httpjson.port }}
        maxAttributeValueSize: {{ include "groundcover.nonNegativeInteger" (dict "path" "httpjson.maxAttributeValueSize" "value" (dig "apmIngestor" "otel" "direct" "httpjson" "maxAttributeValueSize" 0 $sensorValues)) }}
        maxFlattenAttributes: {{ include "groundcover.nonNegativeInteger" (dict "path" "httpjson.maxFlattenAttributes" "value" (dig "apmIngestor" "otel" "direct" "httpjson" "maxFlattenAttributes" 0 $sensorValues)) }}
        maxRequestBodySize: {{ include "groundcover.nonNegativeInteger" (dict "path" "httpjson.maxRequestBodySize" "value" (dig "apmIngestor" "otel" "direct" "httpjson" "maxRequestBodySize" 0 $sensorValues)) }}
      firehose:
        enabled: {{ $sensorValues.apmIngestor.otel.direct.firehose.enabled }}
        port: {{ $sensorValues.apmIngestor.otel.direct.firehose.port }}
      loki:
        enabled: {{ $sensorValues.apmIngestor.otel.direct.loki.enabled }}
        port: {{ $sensorValues.apmIngestor.otel.direct.loki.port }}
      rum:
        enabled: {{ $sensorValues.apmIngestor.otel.direct.rum.enabled }}
        port: {{ $sensorValues.apmIngestor.otel.direct.rum.port }}
        maxEventAge: {{ $sensorValues.apmIngestor.otel.direct.rum.maxEventAge | default "0s" | quote }}
        maxFutureSkew: {{ $sensorValues.apmIngestor.otel.direct.rum.maxFutureSkew | default "0s" | quote }}
      statsd:
        enabled: {{ dig "apmIngestor" "otel" "direct" "statsd" "enabled" false $sensorValues }}
        port: {{ dig "apmIngestor" "otel" "direct" "statsd" "port" 8125 $sensorValues }}
        aggregationInterval: {{ dig "apmIngestor" "otel" "direct" "statsd" "aggregationInterval" "60s" $sensorValues }}
        histogramBuckets: {{ dig "apmIngestor" "otel" "direct" "statsd" "histogramBuckets" (list) $sensorValues | toJson }}
        timerHistogramBuckets: {{ dig "apmIngestor" "otel" "direct" "statsd" "timerHistogramBuckets" (list) $sensorValues | toJson }}
{{ end }}
{{- $enabled := and
    (eq (include "telemetry.enabled" .) "true")
    (eq (lower (tpl (toString $sensorValues.pprof.enabled) .)) "true")
    (eq (lower (toString $sensorValues.ingestionEnabled)) "true")
    (eq (lower (toString (dig "receivers" "profiles" "enabled" false $sensorValues))) "true") }}
pprof:
  enabled: {{ $enabled }}
  cpuSamplingDuration: {{ $sensorValues.pprof.cpuSamplingDuration }}
  mutexProfiler:
    enabled: {{ dig "pprof" "mutexProfiler" "enabled" false $sensorValues }}
    fraction: {{ dig "pprof" "mutexProfiler" "fraction" 10 $sensorValues }}
  {{- if $enabled }}
  pyroscopeUploader:
    enabled: true
    pushURL: {{ printf "http://127.0.0.1:%d" (int (dig "receivers" "profiles" "port" 8028 $sensorValues)) | quote }}
  {{- end }}
  backoffTicker:
    interval: {{ $sensorValues.pprof.backoffTicker.interval }}
    exponent: {{ $sensorValues.pprof.backoffTicker.exponent }}
  memoryTicker:
    enabled: {{ $sensorValues.pprof.memoryTicker.enabled }}
    interval: {{ $sensorValues.pprof.memoryTicker.interval }}
    jumpSizeInBytes: {{ $sensorValues.pprof.memoryTicker.jumpSizeInBytes }}
    windowSize: {{ $sensorValues.pprof.memoryTicker.windowSize }}
    initialWait: {{ $sensorValues.pprof.memoryTicker.initialWait }}
  cpuTicker:
    enabled: {{ $sensorValues.pprof.cpuTicker.enabled }}
    interval: {{ $sensorValues.pprof.cpuTicker.interval }}
    jumpSizeInMCPU: {{ $sensorValues.pprof.cpuTicker.jumpSizeInMCPU }}
    windowSize: {{ $sensorValues.pprof.cpuTicker.windowSize }}
    initialWait: {{ $sensorValues.pprof.cpuTicker.initialWait }}

clusterId: {{ include "groundcover.clusterId" . }}
region: {{ .Values.region }}
env: {{ include "groundcover.env" . }}
envType: {{ .Values.env_type }}

fleetClientConfig:
  enabled: {{ .Values.global.fleetmanager.enabled }}
  url: {{ include "fleet-manager.url" . }}
  commandsURL: {{ include "fleet-manager.commands.url" . }}
  requestIntervalEnabled: {{ .Values.fleetClientConfig.requestIntervalEnabled }}
  maximumInitialJitter: {{ .Values.fleetClientConfig.maximumInitialJitter }}
  requestInterval: {{ .Values.fleetClientConfig.requestInterval }}
  initialUpdateTimeout: {{ .Values.fleetClientConfig.initialUpdateTimeout }}
  insecureSkipVerify: {{ .Values.fleetClientConfig.insecureSkipVerify }}
  tlsCertFile: {{ .Values.fleetClientConfig.tlsCertFile | default "" | quote }}
  tlsKeyFile: {{ .Values.fleetClientConfig.tlsKeyFile | default "" | quote }}
  tlsCAFile: {{ .Values.fleetClientConfig.tlsCAFile | default "" | quote }}

logs:
  {{ if $sensorValues.collectionEnabled }}
  scraper:
    positionsFile: {{ .Values.positionsFile }}
    positionsSyncInterval: 10s
    targetSyncInterval: 5s
    dockerMaxLogSize: {{ .Values.maxLogSize }}
    journalConfig: {{ toYaml .Values.journalScraper | nindent 6 }}
    logFileTargets: {{ toYaml .Values.logFileTargets | nindent 6 }}
    vl: {{ toYaml .Values.vlLogTailer | nindent 6 }}
  {{ end }}
  client:
    batchwait: 5000ms
    {{- $logBatchSize := .Values.logBatchSize }}
    {{- if dig "logs" "pipeline" "parallelProcessing" "enabled" false $sensorValues }}
    {{- $logBatchSize = dig "logBatchSize" .Values.logBatchSize $sensorValues }}
    {{- end }}
    batchsize: {{ int64 $logBatchSize }}
    backoffConfig:
      minBackoff: {{ .Values.logBatchMinBackoff }}
      maxBackoff: {{ .Values.logBatchMaxBackoff }}
      maxRetries: {{ .Values.logBatchMaxRetries }}
    timeout: 10s
    useRingBuffer: false
    dropRunningNamespaceLogs: {{  include "groundcover.dropRunningNamespaceLogs" .}}
    logBatchSendQueueWorkerCount: {{ .Values.logBatchSendQueueWorkerCount }} 
    logBatchSendQueueMaxSize : {{ dig "logBatchSendQueueMaxSize" .Values.logBatchSendQueueMaxSize $sensorValues }}
    {{- $logQueueMemoryPercentage := dig "logBatchSendQueuePodMemoryPercentage" .Values.logBatchSendQueuePodMemoryPercentage $sensorValues }}
    logBatchSendQueuePodMemoryPercentage: {{ include "groundcover.nonNegativeInteger" (dict "path" "logBatchSendQueuePodMemoryPercentage" "value" $logQueueMemoryPercentage) }}
    maxLogLinesPerBatch: {{ .Values.maxLogLinesPerBatch }}
    otlpExportLimits:
      jsonFlattenMaxDepth: {{ .Values.jsonFlattenMaxDepth }}
      jsonFlattenMaxAttributes: {{ .Values.jsonFlattenMaxAttributes }}
      maxLogContentSize: {{ .Values.maxLogContentSize }}
      dropRawBody: {{ .Values.dropRawBody }}
    logPatternsConfig:
      enabled: {{ .Values.logPatternsConfig.enabled }}
      logClusterDepth: {{ .Values.logPatternsConfig.logClusterDepth }}
      similarityThreshold: {{ .Values.logPatternsConfig.similarityThreshold }}
      maxChildren: {{ .Values.logPatternsConfig.maxChildren }}
      maxClusters: {{ .Values.logPatternsConfig.maxClusters }}
      paramString: {{ .Values.logPatternsConfig.paramString }}
      maxEvictionRatio: {{ .Values.logPatternsConfig.maxEvictionRatio }}
      maxTokens: {{ .Values.logPatternsConfig.maxTokens }}
      maxContentLength : {{ .Values.logPatternsConfig.maxContentLength }}
      containerIdCacheMaxSize : {{ .Values.logPatternsConfig.containerIdCacheMaxSize }}
      containerIdCacheTTL : {{ .Values.logPatternsConfig.containerIdCacheTTL }}
      summarizerConfig: {{ toYaml .Values.logPatternsConfig.summarizerConfig | nindent 8 }}
    ottlRules: {{ toYaml .Values.ottlRules | nindent 6 }}
  pipeline:
    logDropFilters: {{ toYaml .Values.logsDropFilters | nindent 6}}
    multiLineConfigs: {{ toYaml .Values.logsMultiLines | nindent 6}}
    grokParserConfig: {{ toYaml .Values.grokParserConfig | nindent 6}}
    decolorize: {{ .Values.decolorizeLogs }}
    maxLogSize: {{ .Values.maxLogSize }}
    oldLogDropThreshold: {{ .sensorValues.logs.pipeline.dropOldLogs.dropThreshold }} 
    oldLogDropAlwaysThreshold: {{ .sensorValues.logs.pipeline.dropOldLogs.dropAlwaysThreshold }}
    oldLogDelayStart: {{ .sensorValues.logs.pipeline.dropOldLogs.delayStart }}
    parallelProcessing:
      enabled: {{ dig "logs" "pipeline" "parallelProcessing" "enabled" false $sensorValues }}
    logQuotas:
      dropEnabled: {{ dig "logs" "pipeline" "logQuotas" "dropEnabled" false $sensorValues }}
otelTracesAsLogs: {{ $tracesAsLogs }}
otelPreprocess: true
tracesOtlpEndpoint:
  endpoint: {{ $tracesURL }}
  compression: {{ .Values.global.ingestion.otlpCompression | default "gzip" }}
  insecureSkipVerify: {{ .Values.global.ingestion.tls_skip_verify }}
  writeTimeout: 10s
  tlsCertFile: {{ .Values.global.ingestion.tlsCertFile | default "" | quote }}
  tlsKeyFile: {{ .Values.global.ingestion.tlsKeyFile | default "" | quote }}
  tlsCAFile: {{ .Values.global.ingestion.tlsCAFile | default "" | quote }}
  maxSpansPerMarshal: {{ dig "tracesOtlpEndpoint" "maxSpansPerMarshal" $sensorValues.apmIngestor.tracesOtlpEndpoint.maxSpansPerMarshal $sensorValues }}
  maxIdleConns: {{ dig "apmIngestor" "otlpConnectionPool" "maxIdleConns" 0 $sensorValues }}
  maxIdleConnsPerHost: {{ dig "apmIngestor" "otlpConnectionPool" "maxIdleConnsPerHost" 0 $sensorValues }}
  idleConnTimeout: {{ dig "apmIngestor" "otlpConnectionPool" "idleConnTimeout" "0s" $sensorValues }}
logsOtlpEndpoint:
  endpoint: {{ $logsURL }}
  compression: {{ .Values.global.ingestion.otlpCompression | default "gzip" }}
  insecureSkipVerify: {{ .Values.global.ingestion.tls_skip_verify }}
  writeTimeout: 10s
  tlsCertFile: {{ .Values.global.ingestion.tlsCertFile | default "" | quote }}
  tlsKeyFile: {{ .Values.global.ingestion.tlsKeyFile | default "" | quote }}
  tlsCAFile: {{ .Values.global.ingestion.tlsCAFile | default "" | quote }}
  maxIdleConns: {{ dig "apmIngestor" "otlpConnectionPool" "maxIdleConns" 0 $sensorValues }}
  maxIdleConnsPerHost: {{ dig "apmIngestor" "otlpConnectionPool" "maxIdleConnsPerHost" 0 $sensorValues }}
  idleConnTimeout: {{ dig "apmIngestor" "otlpConnectionPool" "idleConnTimeout" "0s" $sensorValues }}
{{- if $processed }}
useProcessedEndpoints: true
profilesOtlpURL: {{ printf "%s/profiling" $processed | quote }}
{{- else if and (not $internalIngress) (ne (include "ingestion.profiles.otlp.http.url" .) (include "ingestion.custom.otlp.http.url" .)) }}
profilesOtlpURL: {{ include "ingestion.profiles.otlp.http.url" . | quote }}
{{- end }}
customOtlpEndpoint:
  {{- if $processed }}
  endpoint: {{ $processed | quote }}
  queuedAttempts: {{ dig "customOtlpEndpoint" "queuedAttempts" 6 $sensorValues }}
  immediateAttempts: {{ dig "customOtlpEndpoint" "immediateAttempts" 2 $sensorValues }}
  {{- else }}
  endpoint: {{ if $internalIngress }}{{ include "vector.internalIngress.custom.otlp.http.url" . }}{{ else }}{{ include "ingestion.custom.otlp.http.url" . }}{{ end }}
  {{- end }}
  compression: {{ .Values.global.ingestion.otlpCompression | default "gzip" }}
  insecureSkipVerify: {{ .Values.global.ingestion.tls_skip_verify }}
  writeTimeout: 10s
  batchSize: 350
  flushInterval: 1s
  tlsCertFile: {{ .Values.global.ingestion.tlsCertFile | default "" | quote }}
  tlsKeyFile: {{ .Values.global.ingestion.tlsKeyFile | default "" | quote }}
  tlsCAFile: {{ .Values.global.ingestion.tlsCAFile | default "" | quote }}
  maxIdleConns: {{ dig "apmIngestor" "otlpConnectionPool" "maxIdleConns" 0 $sensorValues }}
  maxIdleConnsPerHost: {{ dig "apmIngestor" "otlpConnectionPool" "maxIdleConnsPerHost" 0 $sensorValues }}
  idleConnTimeout: {{ dig "apmIngestor" "otlpConnectionPool" "idleConnTimeout" "0s" $sensorValues }}
{{- if and $sensorValues.writeToObjectStorage (eq $sensorValues.serviceName "ingestor") }}
objectStorage:
{{- include "ingestor.objectStorage.config" . | nindent 2 }}
{{- end }}

{{- if or $sensorValues.piiObfuscation.enabled $sensorValues.piiObfuscation.fingerprinting.enabled -}}
  {{- $piiPath := ternary "ingestor.piiObfuscation" "agent.sensor.piiObfuscation" (eq $sensorValues.serviceName "ingestor") -}}
  {{- $supported := list "aws_arn" "aws_credential" "azure_credential" "basic_auth" "bearer_token" "credit_card"
      "email" "github_token" "gitlab_token" "google_api_key" "ipv4_address" "ipv6_address" "jwt" "mac_address"
      "private_key" "slack_token" "stripe_key" "url" "groundcover_api_key" "anthropic_api_key" "openai_api_key"
      "uuid" "credential_assignment" "phone_number" "handle" "prefixed_id" "gcp_resource_name" "azure_resource_id" -}}
  {{- $patterns := $sensorValues.piiObfuscation.patterns -}}
  {{- if or (not (kindIs "slice" $patterns)) (empty $patterns) -}}
    {{- fail (printf "%s.patterns must be a non-empty list" $piiPath) -}}
  {{- end -}}
  {{- if not (or (deepEqual $patterns (list "secrets")) (deepEqual $patterns (list "all"))) -}}
    {{- range $patterns -}}
      {{- if not (has . $supported) -}}
        {{- fail (printf "unsupported %s pattern %v" $piiPath .) -}}
      {{- end -}}
    {{- end -}}
  {{- end }}
disableDefaultPIIMasking: {{ not $sensorValues.piiObfuscation.enabled }}
disableDefaultPIIFingerprints: {{ not $sensorValues.piiObfuscation.fingerprinting.enabled }}
defaultPIIPatterns:
{{- $patterns | toYaml | nindent 2 }}
{{- end }}

{{ if $sensorValues.tracesStaticOttlRules }}
tracesStaticOttlRules:
{{- $sensorValues.tracesStaticOttlRules | toYaml | nindent 2 }}
{{ end }}

{{ if $sensorValues.collectionEnabled }}
mySqlConfig:
  KeepSQLAlias: true
  ReplaceDigits: true
  CollectCommands: true

postgreSqlConfig:
  DBMS: "postgresql"
  KeepSQLAlias: true
  ReplaceDigits: true
  CollectCommands: true

clickHouseSQLConfig:
  KeepSQLAlias: true
  ReplaceDigits: true
  CollectCommands: true
{{ end }}

telemetry:
  enabled: {{ include "telemetry.enabled" . }}
  metrics:
    remoteStorage:
      enabled: {{ not .Values.tags.incloud }}
      url: {{ include "sensor.telemetry.metrics.url" . }}
      interval: {{ include "telemetry.metrics.interval" . }}
    localStorage:
      enabled: {{ .Values.global.telemetry.metrics.localStorage.enabled }}
      url: {{ default (include "metrics-ingester.promethues-exposition.http.url" .) .Values.global.telemetry.metrics.localStorage.url }}
      interval: {{ .Values.global.telemetry.metrics.localStorage.interval }}
      tlsSkipVerify: {{ .Values.global.telemetry.metrics.localStorage.tlsSkipVerify }}

{{ if $sensorValues.collectionEnabled }}
k8sEntitiesWatch:
{{- include "groundcover.watchWithGlobalNameFrom" (dict "watch" $sensorValues.k8sEntitiesWatch "global" .Values.global.workloadNameFrom) | nindent 6 }}
{{ end }}

{{ if $sensorValues.collectionEnabled }}
{{ if $sensorValues.sensitiveHeadersObfuscationConfig }}
sensitiveHeadersObfuscationConfig: 
  enabled: {{ coalesce $sensorValues.obfuscateData $sensorValues.sensitiveHeadersObfuscationConfig.enabled }}
  caseSensitive: false
  mode: {{ $sensorValues.sensitiveHeadersObfuscationConfig.mode }}
  specificKeys: {{ $sensorValues.sensitiveHeadersObfuscationConfig.specificKeys | toJson }}
{{ end }}
{{ end }}
{{ if $sensorValues.capturedCredentials }}
capturedCredentials: {{ $sensorValues.capturedCredentials | toJson }}
{{ end }}
{{- end -}}

{{- define "groundcover.sensor.service.ingestion-ports" -}}
{{- $sensorValues := .sensorValues -}}
{{- if $sensorValues.ingestionEnabled }}
{{- if and $sensorValues.apmIngestor.dataDog.enabled $sensorValues.apmIngestor.dataDog.tracesPort }}
- protocol: TCP
  name: dd-traces
  port: {{ $sensorValues.apmIngestor.dataDog.tracesPort }}
  targetPort: {{ $sensorValues.apmIngestor.dataDog.tracesPort }}
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.zipkin.enabled $sensorValues.apmIngestor.otel.direct.zipkin.port }}
- protocol: TCP
  name: zipkin
  port: {{ $sensorValues.apmIngestor.otel.direct.zipkin.port }}
  targetPort: {{ $sensorValues.apmIngestor.otel.direct.zipkin.port }}
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.otlp.enabled $sensorValues.apmIngestor.otel.direct.otlp.grpcPort }}
- protocol: TCP
  name: otlp-grpc
  port: {{ $sensorValues.apmIngestor.otel.direct.otlp.grpcPort }}
  targetPort: {{ $sensorValues.apmIngestor.otel.direct.otlp.grpcPort }}
  appProtocol: grpc
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.otlp.enabled $sensorValues.apmIngestor.otel.direct.otlp.httpPort }}
- protocol: TCP
  name: otlp-http
  port: {{ $sensorValues.apmIngestor.otel.direct.otlp.httpPort }}
  targetPort: {{ $sensorValues.apmIngestor.otel.direct.otlp.httpPort }}
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.jaeger.enabled $sensorValues.apmIngestor.otel.direct.jaeger.grpcPort }}
- protocol: TCP
  name: jeager-grpc
  port: {{ $sensorValues.apmIngestor.otel.direct.jaeger.grpcPort }}
  targetPort: {{ $sensorValues.apmIngestor.otel.direct.jaeger.grpcPort }}
  appProtocol: grpc
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.jaeger.enabled $sensorValues.apmIngestor.otel.direct.jaeger.thriftHttpPort }}
- protocol: TCP
  name: jeager-thrift-http
  port: {{ $sensorValues.apmIngestor.otel.direct.jaeger.thriftHttpPort }}
  targetPort: {{ $sensorValues.apmIngestor.otel.direct.jaeger.thriftHttpPort }}
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.jaeger.enabled $sensorValues.apmIngestor.otel.direct.jaeger.thriftBinaryPort }}
- protocol: UDP
  name: jeager-thrift-binary
  port: {{ $sensorValues.apmIngestor.otel.direct.jaeger.thriftBinaryPort }}
  targetPort: {{ $sensorValues.apmIngestor.otel.direct.jaeger.thriftBinaryPort }}
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.jaeger.enabled $sensorValues.apmIngestor.otel.direct.jaeger.thriftCompactPort }}
- protocol: UDP
  name: jeager-thrift-compact
  port: {{ $sensorValues.apmIngestor.otel.direct.jaeger.thriftCompactPort }}
  targetPort: {{ $sensorValues.apmIngestor.otel.direct.jaeger.thriftCompactPort }}
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.httpjson.enabled $sensorValues.apmIngestor.otel.direct.httpjson.port }}
- protocol: TCP
  name: http-json
  port: {{ $sensorValues.apmIngestor.otel.direct.httpjson.port }}
  targetPort: {{ $sensorValues.apmIngestor.otel.direct.httpjson.port }}
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.firehose.enabled $sensorValues.apmIngestor.otel.direct.firehose.port }}
- protocol: TCP
  name: firehose
  port: {{ $sensorValues.apmIngestor.otel.direct.firehose.port }}
  targetPort: {{ $sensorValues.apmIngestor.otel.direct.firehose.port }}
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.loki.enabled $sensorValues.apmIngestor.otel.direct.loki.port }}
- protocol: TCP
  name: loki
  port: {{ $sensorValues.apmIngestor.otel.direct.loki.port }}
  targetPort: {{ $sensorValues.apmIngestor.otel.direct.loki.port }}
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.rum.enabled $sensorValues.apmIngestor.otel.direct.rum.port }}
- protocol: TCP
  name: rum
  port: {{ $sensorValues.apmIngestor.otel.direct.rum.port }}
  targetPort: {{ $sensorValues.apmIngestor.otel.direct.rum.port }}
{{- end }}
{{- if and (dig "apmIngestor" "otel" "direct" "statsd" "enabled" false $sensorValues) (dig "apmIngestor" "otel" "direct" "statsd" "port" 0 $sensorValues) }}
- protocol: UDP
  name: statsd
  port: {{ dig "apmIngestor" "otel" "direct" "statsd" "port" 8125 $sensorValues }}
  targetPort: {{ dig "apmIngestor" "otel" "direct" "statsd" "port" 8125 $sensorValues }}
{{- end }}
{{- if and ($sensorValues.rum) $sensorValues.rum.sourceMaps.enabled $sensorValues.rum.sourceMaps.port }}
- protocol: TCP
  name: rum-sourcemaps
  port: {{ $sensorValues.rum.sourceMaps.port }}
  targetPort: {{ $sensorValues.rum.sourceMaps.port }}
{{- end }}
{{- if and (dig "receivers" "profiles" "enabled" false $sensorValues) (dig "receivers" "profiles" "port" 0 $sensorValues) }}
- protocol: TCP
  name: profiles
  port: {{ dig "receivers" "profiles" "port" 8028 $sensorValues }}
  targetPort: {{ dig "receivers" "profiles" "port" 8028 $sensorValues }}
{{- end }}
{{- if and (eq "true" (include "groundcover.sensor.receivers.remotewrite.enabled" .)) (include "groundcover.sensor.receivers.remotewrite.port" .) }}
- protocol: TCP
  name: prometheus-remote-write
  port: {{ include "groundcover.sensor.receivers.remotewrite.port" . }}
  targetPort: {{ include "groundcover.sensor.receivers.remotewrite.port" . }}
{{- end }}
{{- if and $sensorValues.receivers.prometheusimport.enabled $sensorValues.receivers.prometheusimport.port }}
- protocol: TCP
  name: prom-import
  port: {{ $sensorValues.receivers.prometheusimport.port }}
  targetPort: {{ $sensorValues.receivers.prometheusimport.port }}
{{- end }}
{{- if and $sensorValues.healthProbe.enabled $sensorValues.healthProbe.port }}
- protocol: TCP
  name: health-http
  port: {{ $sensorValues.healthProbe.port }}
  targetPort: {{ $sensorValues.healthProbe.port }}
{{- end }}
{{- end }}
{{- end -}}

{{- define "groundcover.sensor.deployment.gomemlimitEnv" -}}
- name: GC_MEMORY_LIMIT_BYTES
  valueFrom:
    resourceFieldRef:
      containerName: {{ .containerName }}
      resource: limits.memory
      divisor: "1"
{{- end -}}

{{- define "groundcover.sensor.deployment.ingestion-ports" -}}
{{- $sensorValues := .sensorValues -}}
{{- if $sensorValues.ingestionEnabled }}
{{- if and $sensorValues.apmIngestor.dataDog.enabled $sensorValues.apmIngestor.dataDog.tracesPort }}
- containerPort: {{ $sensorValues.apmIngestor.dataDog.tracesPort }}
  name: dd-traces
  protocol: TCP
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.zipkin.enabled $sensorValues.apmIngestor.otel.direct.zipkin.port }}
- containerPort: {{ $sensorValues.apmIngestor.otel.direct.zipkin.port }}
  name: zipkin
  protocol: TCP
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.otlp.enabled $sensorValues.apmIngestor.otel.direct.otlp.grpcPort }}
- containerPort: {{ $sensorValues.apmIngestor.otel.direct.otlp.grpcPort }}
  name: otlp-grpc
  protocol: TCP
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.otlp.enabled $sensorValues.apmIngestor.otel.direct.otlp.httpPort }}
- containerPort: {{ $sensorValues.apmIngestor.otel.direct.otlp.httpPort }}
  name: otlp-http
  protocol: TCP
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.jaeger.enabled $sensorValues.apmIngestor.otel.direct.jaeger.grpcPort }}
- containerPort: {{ $sensorValues.apmIngestor.otel.direct.jaeger.grpcPort }}
  name: jaeger-grpc
  protocol: TCP     
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.jaeger.enabled $sensorValues.apmIngestor.otel.direct.jaeger.thriftHttpPort }}
- containerPort: {{ $sensorValues.apmIngestor.otel.direct.jaeger.thriftHttpPort }}
  name: jaeger-th-http
  protocol: TCP     
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.jaeger.enabled $sensorValues.apmIngestor.otel.direct.jaeger.thriftBinaryPort }}
- containerPort: {{ $sensorValues.apmIngestor.otel.direct.jaeger.thriftBinaryPort }}
  name: jaeger-th-bin
  protocol: UDP     
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.jaeger.enabled $sensorValues.apmIngestor.otel.direct.jaeger.thriftCompactPort }}
- containerPort: {{ $sensorValues.apmIngestor.otel.direct.jaeger.thriftCompactPort }}
  name: jaeger-th-comp
  protocol: UDP     
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.httpjson.enabled $sensorValues.apmIngestor.otel.direct.httpjson.port }}
- containerPort: {{ $sensorValues.apmIngestor.otel.direct.httpjson.port }}
  name: http-json
  protocol: TCP
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.firehose.enabled $sensorValues.apmIngestor.otel.direct.firehose.port }}
- containerPort: {{ $sensorValues.apmIngestor.otel.direct.firehose.port }}
  name: firehose
  protocol: TCP
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.loki.enabled $sensorValues.apmIngestor.otel.direct.loki.port }}
- containerPort: {{ $sensorValues.apmIngestor.otel.direct.loki.port }}
  name: loki-http
  protocol: TCP
{{- end }}
{{- if and $sensorValues.apmIngestor.otel.direct.rum.enabled $sensorValues.apmIngestor.otel.direct.rum.port }}
- containerPort: {{ $sensorValues.apmIngestor.otel.direct.rum.port }}
  name: rum
  protocol: TCP
{{- end }}
{{- if and (dig "apmIngestor" "otel" "direct" "statsd" "enabled" false $sensorValues) (dig "apmIngestor" "otel" "direct" "statsd" "port" 0 $sensorValues) }}
- containerPort: {{ dig "apmIngestor" "otel" "direct" "statsd" "port" 8125 $sensorValues }}
  name: statsd
  protocol: UDP
{{- end }}
{{- if and ($sensorValues.rum) $sensorValues.rum.sourceMaps.enabled $sensorValues.rum.sourceMaps.port }}
- containerPort: {{ $sensorValues.rum.sourceMaps.port }}
  name: rum-sourcemaps
  protocol: TCP
{{- end }}
{{- if and (dig "receivers" "profiles" "enabled" false $sensorValues) (dig "receivers" "profiles" "port" 0 $sensorValues) }}
- containerPort: {{ dig "receivers" "profiles" "port" 8028 $sensorValues }}
  name: profiles
  protocol: TCP
{{- end }}
{{- if and (eq "true" (include "groundcover.sensor.receivers.remotewrite.enabled" .)) (include "groundcover.sensor.receivers.remotewrite.port" .) }}
- containerPort: {{ include "groundcover.sensor.receivers.remotewrite.port" . }}
  name: remote-write
  protocol: TCP
{{- end }}
{{- if and $sensorValues.receivers.prometheusimport.enabled $sensorValues.receivers.prometheusimport.port }}
- containerPort: {{ $sensorValues.receivers.prometheusimport.port }}
  name: prom-import
  protocol: TCP
{{- end }}
{{- end }}
{{- /* Health is probed whether or not the sensor ingests. */}}
{{- if $sensorValues.healthProbe.enabled }}
- containerPort: {{ $sensorValues.healthProbe.port }}
  name: health-http
{{- end }}
{{- end -}}

{{- define "groundcover.sensor.tracefs.mount.path" -}}
  {{- if .sensorValues.useOldTracefsMountPath -}}
    /sys/kernel/debug/tracing
  {{- else -}}
    /sys/kernel/tracing
  {{- end -}}
{{- end -}}
