{{- define "serviceAuth.enabled" -}}
    {{- or (and .Values.global.backend.enabled .Values.global.fleetmanager.enabled) .Values.global.commHub.enabled -}}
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
{{- if .Values.serviceAuth.existingSecret -}}
    {{- $key | b64dec | default (printf "existing-%s" .Values.serviceAuth.existingSecret) -}}
{{- else if and $key (eq (dig "metadata" "annotations" "groundcover.com/key-rotation" "" $secret) (.Values.serviceAuth.rotation | default "" | toString)) -}}
    {{- $key | b64dec -}}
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
      name: {{ include "serviceAuth.secretName" . | quote }}
      key: signing-key
{{- end -}}
{{- end -}}
