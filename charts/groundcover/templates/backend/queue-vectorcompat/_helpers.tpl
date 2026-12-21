{{- define "queue-vectorcompat.enabled" -}}
{{- if and .Values.global.backend.enabled .Values.global.queueVectorcompat.enabled -}}true{{- end -}}
{{- end -}}

{{- define "queue-vectorcompat.name" -}}
queue-vectorcompat
{{- end -}}

{{- define "queue-vectorcompat.fullname" -}}
{{- printf "%s-queue-vectorcompat" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "queue-vectorcompat.configMapName" -}}
{{- printf "%s-queue-vectorcompat-config" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "queue-vectorcompat.healthPort" -}}
8686
{{- end -}}

{{- define "queue-vectorcompat.metricsPort" -}}
9598
{{- end -}}

{{- define "queue-vectorcompat.selectorLabels" -}}
app: {{ include "queue-vectorcompat.name" . }}
app.kubernetes.io/instance: {{ .Release.Name | quote }}
{{- end -}}

{{- define "queue-vectorcompat.labels" -}}
{{- include "groundcover.labels" . }}
app: {{ include "queue-vectorcompat.name" . }}
app.kubernetes.io/name: {{ include "queue-vectorcompat.name" . }}
app.kubernetes.io/instance: {{ .Release.Name | quote }}
{{- end -}}

{{- define "queue-vectorcompat.image" -}}
{{- $img := .Values.queueVectorcompat.image -}}
{{- printf "%s/%s:%s" (tpl $img.registry .) (tpl $img.repository .) (tpl (toString $img.tag) .) -}}
{{- end -}}

{{- define "queue-vectorcompat.serviceAccountName" -}}
{{- $sa := .Values.queueVectorcompat.serviceAccount -}}
{{- if $sa.create -}}
{{- default (include "queue-vectorcompat.fullname" .) $sa.name -}}
{{- else -}}
{{- default "default" $sa.name -}}
{{- end -}}
{{- end -}}

{{- define "queue-vectorcompat.config" -}}
{{- $listeners := dict
  "logs" (printf ":%s" (include "vector.cluster.otlp.http.logs.port" . | trim))
  "traces" (printf ":%s" (include "vector.cluster.otlp.http.traces.port" . | trim))
  "custom" (printf ":%s" (include "vector.cluster.otlp.http.custom.port" . | trim))
  "health" (printf ":%s" (include "queue-vectorcompat.healthPort" .))
  "metrics" (printf ":%s" (include "queue-vectorcompat.metricsPort" .)) -}}
{{- $s3 := dict
  "bucket" (include "bucket-streamer.objectStore.bucket" .)
  "region" (include "bucket-streamer.objectStore.region" .) -}}
{{- with .Values.bucketStreamer.objectStore.endpoint -}}
{{- $_ := set $s3 "endpoint" (tpl . $) -}}
{{- end -}}
{{- $provider := include "bucket-streamer.objectStore.provider" . -}}
{{- $cloud := .Values.queueVectorcompat.objectStore.cloud | default (get (dict "s3" "aws" "gcs" "gcs") $provider) -}}
{{- if not (has $cloud (list "aws" "gcs")) -}}
{{- fail (printf "queueVectorcompat: cloud %q (object store %q) is not supported; vectorcompat writes to s3 (aws) or gcs" $cloud $provider) -}}
{{- end -}}
{{- $generated := dict "listeners" $listeners "object_storage" (dict "cloud" $cloud "s3" $s3) -}}
{{- $user := dict -}}
{{- with .Values.queueVectorcompat.config -}}
{{- $user = fromYaml (tpl (toYaml .) $) -}}
{{- end -}}
{{- toYaml (merge $generated $user) -}}
{{- end -}}
