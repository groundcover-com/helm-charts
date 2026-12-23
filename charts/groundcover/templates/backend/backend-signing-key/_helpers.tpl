{{- define "backendSigningKey.enabled" -}}
    {{- and .Values.global.commHub.enabled (.Values.portal | dig "backendSigningKey" "enabled" false) -}}
{{- end -}}
{{- define "backendSigningKey.secretName" -}}
    {{- .Values.portal.backendSigningKey.existingSecret | default (printf "%s-backend-signing-key" .Release.Name | trunc 63 | trimSuffix "-") -}}
{{- end -}}
{{- define "backendSigningKey.key" -}}
{{- $secret := (lookup "v1" "Secret" .Release.Namespace (include "backendSigningKey.secretName" .) | default dict) -}}
{{- $key := get ((get $secret "data") | default dict) "private-key" -}}
{{- if .Values.portal.backendSigningKey.existingSecret -}}
    {{- $key | b64dec | default (printf "existing-%s" .Values.portal.backendSigningKey.existingSecret) -}}
{{- else if and $key (eq (dig "metadata" "annotations" "groundcover.com/key-rotation" "" $secret) (.Values.portal.backendSigningKey.rotation | default "" | toString)) -}}
    {{- $key | b64dec -}}
{{- else -}}
    {{- genPrivateKey "ecdsa" -}}
{{- end -}}
{{- end -}}
{{- define "backendSigningKey.checksum" -}}
{{- if eq (include "backendSigningKey.enabled" .) "true" -}}
checksum/backend-signing-key: {{ include "backendSigningKey.key" . | sha256sum }}
{{- end -}}
{{- end -}}
{{- define "backendSigningKey.env" -}}
{{- if eq (include "backendSigningKey.enabled" .) "true" -}}
- name: GC_BACKEND_SIGNING_KEY
  valueFrom:
    secretKeyRef:
      name: {{ include "backendSigningKey.secretName" . | quote }}
      key: private-key
- name: GC_BACKEND_SIGNING_KEY_OWNER
  value: {{ printf "%s/%s" (.Values.global.backend.tenantUuid | default "") (.Values.global.backend.name | default "") | quote }}
{{- end -}}
{{- end -}}
