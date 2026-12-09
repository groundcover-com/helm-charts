{{- define "fleet-manager.fullname" -}}
    {{- printf "%s-fleet-manager" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- define "quotas.enabled" -}}
    {{- and .Values.global.backend.enabled .Values.global.fleetmanager.enabled .Values.global.quotas.enabled -}}
{{- end -}}
