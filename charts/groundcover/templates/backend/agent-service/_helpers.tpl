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
{{- $ai := .Values.global.aiO11yService -}}
{{- and .Values.global.backend.enabled $ai.enabled (eq (toString $ai.workerEnabled) "true")
    .Values.agentService.enabled (eq (toString .Values.agentService.aiO11yInference.enabled) "true") -}}
{{- end -}}

{{- define "ai-o11y-inference.autoscaling.enabled" -}}
{{- $scaling := .Values.agentService.aiO11yInference.autoscaling | default dict -}}
{{- and (eq (include "ai-o11y-inference.enabled" .) "true") (eq (toString $scaling.enabled) "true")
    (.Capabilities.APIVersions.Has "operator.groundcover.com/v1alpha1/HorizontalAutoscaler") -}}
{{- end -}}

{{- define "agent-service.workloads" -}}
- agent-service
{{- if eq (include "ai-o11y-inference.enabled" .) "true" }}
- ai-o11y-inference
{{- end }}
{{- end -}}
