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
{{- define "fleet-manager.secretEncryption.secretName" -}}
    {{- .Values.fleetManager.secretEncryption.existingSecret | default (printf "%s-fleet-manager-encryption" .Release.Name | trunc 63 | trimSuffix "-") -}}
{{- end -}}
{{- define "fleet-manager.secretEncryption.clusterReachable" -}}
    {{- if or (lookup "v1" "Secret" .Release.Namespace (include "fleet-manager.secretEncryption.secretName" .)) (lookup "v1" "Secret" .Release.Namespace "") -}}true{{- end -}}
{{- end -}}
{{- define "fleet-manager.secretEncryption.generates" -}}
    {{- and (not .Values.fleetManager.secretEncryption.existingSecret) (include "fleet-manager.secretEncryption.clusterReachable" .) -}}
{{- end -}}
{{- define "fleet-manager.secretEncryption.rotationText" -}}
{{- if kindIs "string" . -}}{{ . }}{{- else if . -}}{{ toJson . }}{{- end -}}
{{- end -}}
{{- define "fleet-manager.secretEncryption.generatedKeys" -}}
{{- $v := .Values.fleetManager.secretEncryption -}}
{{- $secret := (lookup "v1" "Secret" .Release.Namespace (include "fleet-manager.secretEncryption.secretName" .) | default dict) -}}
{{- $data := (get $secret "data") | default dict -}}
{{- $current := (get $data "current-key") | default "" | b64dec -}}
{{- $previous := (get $data "previous-key") | default "" | b64dec -}}
{{- $live := (get $data "rotation") | default "" | b64dec -}}
{{- $rotation := include "fleet-manager.secretEncryption.rotationText" $v.rotation -}}
{{- $completed := include "fleet-manager.secretEncryption.rotationText" $v.completedRotation -}}
{{- if and $completed (eq $completed $live) -}}
    {{- $previous = "" -}}
{{- end -}}
{{- if not $current -}}
    {{- $current = randBytes 32 -}}
{{- else if ne $live $rotation -}}
    {{- if not $rotation -}}
        {{- fail (printf "fleetManager.secretEncryption.rotation is empty, but the current key came from rotation %q. Set it back to %q to keep the key, or to a new value to rotate it." $live $live) -}}
    {{- else if eq $completed $rotation -}}
        {{- fail (printf "fleetManager.secretEncryption.completedRotation is %q, but that rotation only starts with this upgrade. Set completedRotation once fleet-manager logs that the rotation is complete." $completed) -}}
    {{- else if $previous -}}
        {{- fail (printf "fleetManager.secretEncryption.rotation changed to %q, but rotation %q isn't complete: stored secrets may still need the key it replaced, and another rotation would drop that key. Once fleet-manager logs that rotation %q is complete, set fleetManager.secretEncryption.completedRotation to %q and upgrade again." $rotation $live $live $live) -}}
    {{- end -}}
    {{- $previous = $current -}}
    {{- $current = randBytes 32 -}}
{{- end -}}
{{- dict "current" $current "previous" $previous "rotation" $rotation | toJson -}}
{{- end -}}
{{- define "fleet-manager.secretEncryption.checksum" -}}
{{- $v := .Values.fleetManager.secretEncryption -}}
{{- if $v.existingSecret -}}
{{- $secret := (lookup "v1" "Secret" .Release.Namespace $v.existingSecret | default dict) -}}
checksum/secret-encryption: {{ (get $secret "data") | default dict | toJson | printf "%s/%s/%s" $v.existingSecret (include "fleet-manager.secretEncryption.rotationText" $v.rotation) | sha256sum }}
{{- else if eq (include "fleet-manager.secretEncryption.generates" .) "true" -}}
checksum/secret-encryption: {{ include "fleet-manager.secretEncryption.generatedKeys" . | sha256sum }}
{{- end -}}
{{- end -}}
{{- define "fleet-manager.secretEncryption.env" -}}
- name: GC_SECRET_ENCRYPTION_KEY
  valueFrom:
    secretKeyRef:
      name: {{ include "fleet-manager.secretEncryption.secretName" . | quote }}
      key: current-key
{{- if not .Values.fleetManager.secretEncryption.existingSecret }}
      optional: true
{{- end }}
- name: GC_SECRET_ENCRYPTION_PREVIOUS_KEY
  valueFrom:
    secretKeyRef:
      name: {{ include "fleet-manager.secretEncryption.secretName" . | quote }}
      key: previous-key
      optional: true
- name: GC_SECRET_ENCRYPTION_ROTATION
  valueFrom:
    secretKeyRef:
      name: {{ include "fleet-manager.secretEncryption.secretName" . | quote }}
      key: rotation
      optional: true
- name: GC_SECRET_ENCRYPTION_LIVE_FILE
  value: /etc/secret-encryption-live/rotation
{{- end -}}
{{- define "fleet-manager.secretEncryption.liveName" -}}
    {{- printf "%s-fleet-manager-encryption-live" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
