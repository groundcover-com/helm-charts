{{- define "quota-enforcer.fullname" -}}
{{- printf "%s-quota-enforcer" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
