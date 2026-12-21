{{- define "k8s-watcher.serviceAccountName" -}}
k8s-watcher
{{- end -}}

{{- define "k8s-watcher.entityEnabled" -}}
{{- $config := dig .kind (dict "enabled" true) .watch -}}
{{- if not (kindIs "bool" $config.enabled) -}}
{{- fail (printf "k8sWatcher.watch.%s.enabled must be an unquoted boolean" .kind) -}}
{{- end -}}
{{- if $config.enabled }}true{{ end -}}
{{- end }}

{{- define "k8s-watcher.entityRbacMetadata" -}}
annotations:
  groundcover_version: {{ default .Chart.AppVersion .Values.global.origin.tag }}
  {{- with .Values.rbac.annotations }}
  {{- toYaml . | nindent 2 }}
  {{- end }}
labels:
  {{- include "groundcover.labels" . | nindent 2 }}
  {{- with .Values.rbac.labels }}
  {{- toYaml . | nindent 2 }}
  {{- end }}
{{- end }}
