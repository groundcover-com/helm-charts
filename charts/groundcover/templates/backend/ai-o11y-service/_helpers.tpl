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

{{- define "ai-o11y.scrapePartOf" -}}
{{- $partOf := include "groundcover.labels.partOf" . -}}
{{- ternary "groundcover-ai-o11y" $partOf (eq $partOf "groundcover") -}}
{{- end -}}

{{- define "ai-o11y.metricsCluster" -}}
{{- .Values.aiO11yService.autoscaling.scrapeCluster | default (include "groundcover.clusterId" .) -}}
{{- end -}}

{{- define "ai-o11y-service.autoscaling.enabled" -}}
{{- $ai := .Values.global.aiO11yService -}}
{{- $scaling := .Values.aiO11yService.autoscaling -}}
{{- if and .Values.global.backend.enabled $ai.enabled (eq (toString $ai.workerEnabled) "true")
      (eq (toString $scaling.enabled) "true")
      (.Capabilities.APIVersions.Has "operator.groundcover.com/v1alpha1/HorizontalAutoscaler")
      (or $scaling.downstreamHeadroomQuery (eq (include "ai-o11y-inference.enabled" .) "true")) -}}
true
{{- else -}}
false
{{- end -}}
{{- end -}}
