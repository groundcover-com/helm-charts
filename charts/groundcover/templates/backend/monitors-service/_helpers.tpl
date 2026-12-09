{{- define "monitors-service.fullname" -}}
{{- printf "%s-monitors-service" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "monitors-service.url" -}}
{{- printf "http://%s:%v" (include "monitors-service.fullname" .) .Values.monitorsService.httpPort -}}
{{- end -}}

{{/* Container env shared by the deployment and the reconcile CronJob. */}}
{{- define "monitors-service.containerEnv" -}}
env:
- name: GC_GROUNDCOVERVERSION
  valueFrom:
    fieldRef:
      fieldPath: metadata.annotations['groundcover_version']
{{- if eq (include "telemetry.enabled" .) "true" }}
- name: GC_TRACING_HEADERS_APIKEY
  valueFrom:
    secretKeyRef:
      key: {{ template "groundcover.apikeySecretKey" . }}
      name: {{ template "groundcover.apikeySecretName" . }}
{{- end }}
- name: GC_POSTGRES_PASS
  valueFrom:
    secretKeyRef:
      name: {{ include "postgresql.secretName" . }}
      key: {{ include "postgresql.adminPasswordKey" . }}
{{- with .Values.monitorsService.env }}
{{ tpl (toYaml .) $ }}
{{- end }}
- name: POD_NAME
  valueFrom:
    fieldRef:
      fieldPath: metadata.name
envFrom:
  - secretRef:
      name: {{include "groundcover.config.secretName" .}}
image: {{ tpl .Values.monitorsService.image.repository . }}:{{ tpl .Values.monitorsService.image.tag . }}
imagePullPolicy: Always
{{- end -}}

{{/* Pod placement shared by the deployment and the reconcile CronJob. */}}
{{- define "monitors-service.podPlacement" -}}
{{- if .Values.monitorsService.tolerations }}
tolerations:
{{ toYaml .Values.monitorsService.tolerations | indent 2 }}
{{- end }}
{{- if .Values.monitorsService.affinity }}
affinity:
{{ toYaml .Values.monitorsService.affinity | indent 2 }}
{{- end }}
{{- if .Values.monitorsService.nodeSelector }}
nodeSelector:
{{ toYaml .Values.monitorsService.nodeSelector | indent 2 }}
{{- end }}
imagePullSecrets: {{ include "imagePullSecrets" . }}
{{- if .Values.monitorsService.priorityClassName }}
priorityClassName: {{ .Values.monitorsService.priorityClassName }}
{{- end }}
{{- end -}}

{{- define "monitors-service.waitForSchemaInitContainer" -}}
{{- $monitorsSchemaVersion := 2 -}}
- name: wait-for-monitors-schema
  image: {{ include "postgresql.initContainers.image" . }}
  env:
  - name: PGPASSWORD
    valueFrom:
      secretKeyRef:
        name: {{ include "postgresql.secretName" . }}
        key: {{ include "postgresql.adminPasswordKey" . }}
  - name: PGHOST
    value: '{{ tpl .Values.dbManager.db.host . }}'
  - name: PGPORT
    value: '{{ tpl .Values.dbManager.db.port . }}'
  - name: PGUSER
    value: '{{ tpl .Values.dbManager.db.user . }}'
  - name: PGDATABASE
    value: '{{ .Values.global.monitorsStore.dbName }}'
  - name: PGSSLMODE
    value: '{{ .Values.dbManager.db.sslmode }}'
  command:
  - /bin/sh
  - -c
  args:
  - |
    until psql -tAc "SELECT version >= {{ $monitorsSchemaVersion }} AND NOT dirty FROM schema_migrations" 2>/dev/null | grep -q t; do
      echo "waiting for db-manager to migrate the monitors store to version {{ $monitorsSchemaVersion }}"
      sleep 2
    done
{{- end -}}

{{- define "monitors-service.configVolume" -}}
- configMap:
    name: monitors-service-config
  name: monitors-service-config-volume
{{- end -}}

{{- define "monitors-service.configVolumeMount" -}}
- mountPath: /etc/monitors-service
  name: monitors-service-config-volume
{{- end -}}
