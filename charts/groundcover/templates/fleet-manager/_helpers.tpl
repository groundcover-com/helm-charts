{{- define "fleet-manager.fullname" -}}
    {{- printf "%s-fleet-manager" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- define "quotas.enabled" -}}
    {{- and .Values.global.backend.enabled .Values.global.fleetmanager.enabled .Values.global.quotas.enabled -}}
{{- end -}}
{{- define "fleet-manager.serviceAuth.mode" -}}
    {{- $mode := .Values.fleetManager.serviceAuth.mode | default "off" -}}
    {{- if not (has $mode (list "off" "log" "enforce")) -}}
        {{- fail (printf "fleetManager.serviceAuth.mode must be off, log or enforce, got %q" $mode) -}}
    {{- end -}}
    {{- $mode -}}
{{- end -}}
