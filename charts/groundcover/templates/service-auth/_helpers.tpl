{{- define "serviceAuth.enabled" -}}
    {{- and .Values.global.backend.enabled .Values.global.fleetmanager.enabled -}}
{{- end -}}
{{- define "serviceAuth.hasKey" -}}
    {{- or (eq (include "serviceAuth.enabled" .) "true") (not (empty .Values.serviceAuth.existingSecret)) -}}
{{- end -}}
{{- define "serviceAuth.secretName" -}}
    {{- .Values.serviceAuth.existingSecret | default (printf "%s-service-auth" .Release.Name | trunc 63 | trimSuffix "-") -}}
{{- end -}}
{{- define "serviceAuth.key" -}}
{{- $secret := (lookup "v1" "Secret" .Release.Namespace (include "serviceAuth.secretName" .) | default dict) -}}
{{- $key := get ((get $secret "data") | default dict) "signing-key" -}}
{{- if $key -}}
    {{- $key | b64dec -}}
{{- else if .Values.serviceAuth.existingSecret -}}
    {{- printf "existing-%s" .Values.serviceAuth.existingSecret -}}
{{- else -}}
    {{- randAlphaNum 64 -}}
{{- end -}}
{{- end -}}
{{- define "serviceAuth.checksum" -}}
{{- if eq (include "serviceAuth.hasKey" .) "true" -}}
checksum/service-auth: {{ include "serviceAuth.key" . | sha256sum }}
{{- end -}}
{{- end -}}
{{- define "serviceAuth.env" -}}
{{- if eq (include "serviceAuth.hasKey" .) "true" -}}
- name: GC_SERVICE_AUTH_KEY
  valueFrom:
    secretKeyRef:
      name: {{ include "serviceAuth.secretName" . }}
      key: signing-key
{{- end -}}
{{- end -}}
