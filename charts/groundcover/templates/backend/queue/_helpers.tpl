{{- define "queue.enabled" -}}
{{- if and .Values.global.backend.enabled .Values.global.queue.enabled -}}true{{- end -}}
{{- end -}}

{{- define "queue.name" -}}
queue
{{- end -}}

{{/* Keep the single Q's resource names and immutable Deployment selector when splitting it. */}}
{{- define "queue.deploymentSuffix" -}}
{{- if and .queueName (ne .queueName "default") }}-{{ .queueName }}{{ end -}}
{{- end -}}

{{- define "queue.fullname" -}}
{{- printf "%s-queue%s" .Release.Name (include "queue.deploymentSuffix" .) -}}
{{- end -}}

{{- define "queue.configMapName" -}}
{{- printf "%s-config" (include "queue.fullname" .) -}}
{{- end -}}

{{/*
Container ports. The rendered config's listen addresses are generated from these
so the probes, Service and process cannot disagree.
*/}}
{{- define "queue.httpPort" -}}
4318
{{- end -}}

{{- define "queue.grpcPort" -}}
4317
{{- end -}}

{{- define "queue.labels" -}}
{{- include "groundcover.labels" . }}
app: {{ include "queue.name" . }}
app.kubernetes.io/name: {{ include "queue.name" . }}
app.kubernetes.io/instance: {{ include "queue.instance" . | quote }}
{{- with .Values.queue.additionalLabels }}
{{ toYaml . }}
{{- end }}
{{- end -}}

{{- define "queue.selectorLabels" -}}
app: {{ include "queue.name" . }}
app.kubernetes.io/instance: {{ include "queue.instance" . | quote }}
{{- end -}}

{{- define "queue.instance" -}}
{{- if include "queue.deploymentSuffix" . }}{{ include "queue.fullname" . }}{{ else }}{{ .Release.Name }}{{ end -}}
{{- end -}}

{{- define "queue.image" -}}
{{- $img := .Values.queue.image -}}
{{- printf "%s/%s:%s" (tpl $img.registry .) (tpl $img.repository .) (tpl (toString $img.tag) .) -}}
{{- end -}}

{{/*
ServiceAccount the pods run under. A dedicated one is created by default;
set serviceAccount.create=false and serviceAccount.name to reuse an existing
account (e.g. one whose cloud role already grants PutObject on the bucket).
*/}}
{{- define "queue.serviceAccountName" -}}
{{- $sa := .Values.queue.serviceAccount -}}
{{- if $sa.create -}}
{{- default (printf "%s-queue" .Release.Name) $sa.name -}}
{{- else -}}
{{- default "default" $sa.name -}}
{{- end -}}
{{- end -}}

{{/*
The bucket follows vector.objectStorage.s3Bucket under the same producer guard
(allowed: true), unless queue.objectStore.bucket names one explicitly.
*/}}
{{- define "queue.objectStore.bucket" -}}
{{- $os := .Values.queue.objectStore -}}
{{- $vos := .Values.vector.objectStorage -}}
{{- if $os.bucket -}}
{{- tpl $os.bucket . -}}
{{- else if and $vos.allowed $vos.s3Bucket -}}
{{- $vos.s3Bucket -}}
{{- else -}}
{{- fail "queue: no S3 bucket to write to - set queue.objectStore.bucket, or configure vector.objectStorage with allowed: true and s3Bucket" -}}
{{- end -}}
{{- end -}}

{{/*
Both regions unset leaves `default` returning nil, which include stringifies as
Helm's `<no value>` sentinel; collapse it to an empty string so callers can guard.
*/}}
{{- define "queue.objectStore.region" -}}
{{- $region := default .Values.vector.objectStorage.region .Values.queue.objectStore.region -}}
{{- if $region -}}{{- $region -}}{{- end -}}
{{- end -}}

{{- define "queue.objectStore.provider" -}}
{{- $provider := .Values.queue.objectStore.provider | default "s3" -}}
{{- if not (has $provider (list "s3" "gcs")) -}}
{{- fail (printf "queue.objectStore.provider must be s3 or gcs (got %q)" $provider) -}}
{{- end -}}
{{- $provider -}}
{{- end -}}

{{- define "queue.config" -}}
{{- $q := .Values.queue -}}
{{- $provider := include "queue.objectStore.provider" . -}}
{{- $store := dict "provider" $provider "bucket" (include "queue.objectStore.bucket" .) -}}
{{- if eq $provider "s3" }}
{{- with include "queue.objectStore.region" . }}
{{- $_ := set $store "region" . }}
{{- end }}
{{- with $q.objectStore.endpoint }}
{{- $_ := set $store "endpoint" (tpl . $) }}
{{- end }}
{{- if eq (toString $q.objectStore.pathStyle) "true" }}
{{- $_ := set $store "path_style" true }}
{{- end }}
{{- end }}
{{- $server := dict "listen_address" (printf ":%s" (include "queue.httpPort" .)) "grpc_listen_address" (printf ":%s" (include "queue.grpcPort" .)) }}
{{- with (.queueSpec).endpoints }}
{{- $_ := set $server "endpoints" . }}
{{- end }}
{{- $generated := dict "server" $server "store" $store }}
{{- $user := dict }}
{{- with $q.config }}
{{- $user = fromYaml (tpl (toYaml .) $) }}
{{- end }}
{{- with ((.queueSpec).config).chunk }}
{{- $_ := mustMergeOverwrite $user (dict "chunk" .) }}
{{- end }}
{{- toYaml (merge $generated $user) }}
{{- end -}}

{{- define "queue.grpcEnabled" -}}
{{- $ids := .queueSpec.endpoints -}}
{{- if or (not .queueName) (and (kindIs "slice" $ids) (or (has "otlp-logs" $ids) (has "otlp-traces" $ids))) }}true{{ end -}}
{{- end -}}

{{- define "queue.render" -}}
{{- $root := .root -}}
{{- if include "queue.enabled" $root -}}
{{- $deployments := $root.Values.queue.deployments -}}
{{- if not (kindIs "map" $deployments) }}
  {{- fail "queue.deployments must be a map" }}
{{- end }}
{{- range $name, $spec := $deployments | default (dict "" dict) }}
---
{{ include $.template (merge (dict "queueName" $name "queueSpec" $spec) $root) }}
{{- end }}
{{- end }}
{{- end -}}

{{- define "queue.endpointOwners" -}}
{{- $owners := dict -}}
{{- $deployments := .Values.queue.deployments -}}
{{- $server := (include "queue.config" . | fromYaml).server -}}
{{- if $deployments }}
  {{- if hasKey $server "endpoints" }}
    {{- fail "set endpoints on each queue.deployments entry instead of queue.config.server.endpoints" }}
  {{- end }}
{{- else }}
  {{- $endpoints := dig "endpoints" (list "otlp-logs" "otlp-traces" "json-logs" "rum") $server }}
  {{- $deployments = dict "" (dict "endpoints" $endpoints) }}
{{- end }}
{{- $valid := list "otlp-logs" "otlp-traces" "json-logs" "rum" "gc-logs" "gc-traces" "gc-entities" "gc-measurements" "gc-events" "gc-profiling" "gc-rum-events" "gc-session-replay" -}}
{{- range $name, $spec := $deployments }}
  {{- $service := include "queue.fullname" (dict "Release" $.Release "queueName" $name) }}
  {{- $validName := regexMatch "^[a-z0-9]([-a-z0-9]*[a-z0-9])?$" $name }}
  {{- if and $.Values.queue.deployments (or (not $validName) (gt (len $service) 63) (has $name (list "vectorcompat" "bucket-streamer"))) }}
    {{- fail (printf "invalid or reserved queue deployment name %q" $name) }}
  {{- end }}
  {{- if or (not (kindIs "map" $spec)) (not (kindIs "slice" $spec.endpoints)) (not $spec.endpoints) }}
    {{- fail (printf "%s endpoints must be a non-empty list" $service) }}
  {{- end }}
  {{- if and (hasKey $spec "replicas") (not (regexMatch "^[1-9][0-9]*$" (toString $spec.replicas))) }}
    {{- fail (printf "%s replicas must be a positive integer" $service) }}
  {{- end }}
  {{- range $id := $spec.endpoints }}
    {{- if not (has $id $valid) }}
      {{- fail (printf "%s has unknown endpoint %v" $service $id) }}
    {{- end }}
    {{- if and $.Values.queue.deployments (not (hasPrefix "gc-" $id)) }}
      {{- $signal := trimPrefix "otlp-" (trimPrefix "json-" $id) }}
      {{- $drain := get $.Values.queueBucketStreamer.signals $signal }}
      {{- if or (not $drain) (has (lower (toString (dig "enabled" true $drain))) (list "" "false" "0")) }}
        {{- fail (printf "%s requires queueBucketStreamer.signals.%s to drain its objects" $id $signal) }}
      {{- end }}
    {{- end }}
    {{- if hasKey $owners $id }}
      {{- fail (printf "%s is assigned to both %s and %s" $id (get $owners $id) $service) }}
    {{- end }}
    {{- $_ := set $owners $id $service }}
  {{- end }}
{{- end }}
{{- toJson $owners -}}
{{- end -}}
