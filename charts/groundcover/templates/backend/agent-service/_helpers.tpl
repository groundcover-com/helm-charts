{{- define "agent-service.fullname" -}}
{{- printf "%s-agent-service" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "agent-service.values" -}}
{{- toYaml .Values.agentService -}}
{{- end -}}

{{- define "ai-o11y-inference.fullname" -}}
{{- printf "%s-ai-o11y-inference" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "ai-o11y-inference.enabled" -}}
{{- and (.Values.agentService.enabled | default false) (eq (toString .Values.agentService.aiO11yInference.enabled) "true") -}}
{{- end -}}

{{- define "agent-service.workloads" -}}
- agent-service
{{- if eq (include "ai-o11y-inference.enabled" .) "true" }}
- ai-o11y-inference
{{- end }}
{{- end -}}
