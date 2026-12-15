{{- define "ai-o11y-service.fullname" -}}
{{- printf "%s-ai-o11y-service" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "ai-o11y-service.goalsWriteOnce" -}}
{{- if eq (toString .Values.global.aiO11yService.goalsWriteOnce) "true" -}}true{{- end -}}
{{- end -}}

{{- define "ai-o11y-service.sizing" -}}
{{- $service := .Values.aiO11yService -}}
{{- $defaults := ternary $service.workerDefaults $service.pricingDefaults (eq (toString .Values.global.aiO11yService.workerEnabled) "true") -}}
{{- mergeOverwrite (deepCopy $defaults) (pick $service "resources" "postgres") | toYaml -}}
{{- end -}}
