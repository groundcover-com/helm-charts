{{/*
Expand the name of the chart.
*/}}
{{- define "incloud-ingress.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "incloud-ingress.ingressClass" -}}
{{- if .Values.kong.ingressController.ingressClass }}
{{- .Values.kong.ingressController.ingressClass }}
{{- else }}
{{- ternary "groundcover-kong" "kong" .Values.global.airgap }}
{{- end }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "incloud-ingress.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Name of the internal Kong deployment, matching the external Kong's <release>-kong naming.
*/}}
{{- define "incloud-ingress.internalKongName" -}}
{{- printf "%s-kong-internal" .Release.Name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "incloud-ingress.secure" -}}
{{- if (and .Values.kong.proxy.tls.enabled (not .Values.global.airgap)) }}
{{- true -}}
{{- else }}
{{- false -}}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "incloud-ingress.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "incloud-ingress.selectorLabels" -}}
app.kubernetes.io/name: {{ include "incloud-ingress.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "incloud-ingress.labels" -}}
helm.sh/chart: {{ include "incloud-ingress.chart" . }}
{{ include "incloud-ingress.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Common labels for internal-ingress resources, excluding app.kubernetes.io/name
so callers can set their own (kong-internal) without a duplicate key.
*/}}
{{- define "incloud-ingress.internalIngress.commonLabels" -}}
helm.sh/chart: {{ include "incloud-ingress.chart" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "incloud-ingress.datasource.clickhouse.enabled" -}}
{{- if and (eq (toString .Values.datasource.enabled) "true") (eq (toString .Values.datasource.clickhouse.enabled) "true") -}}true{{- end -}}
{{- end }}

{{- define "incloud-ingress.datasource.victoriaMetrics.enabled" -}}
{{- if and (eq (toString .Values.datasource.enabled) "true") (eq (toString .Values.datasource.victoriaMetrics.enabled) "true") -}}true{{- end -}}
{{- end }}
