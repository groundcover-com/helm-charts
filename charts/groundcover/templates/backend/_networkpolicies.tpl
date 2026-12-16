{{- define "networkPolicies.map" -}}
selectors:
  export-service:
    app: export-service
  synthetics-worker:
    app: synthetics-worker
egress:
  export-service:
    block:
    - internal
  synthetics-worker:
    block:
    - internal
{{- end -}}

{{- define "networkPolicies.requireCIDR" -}}
{{- if not (regexMatch `^([0-9]{1,3}\.){3}[0-9]{1,3}/([0-9]|[12][0-9]|3[0-2])$` (toString .cidr)) }}
{{- fail (printf "networkPolicies.%s: %q is not an IPv4 CIDR" .path (toString .cidr)) }}
{{- end }}
{{- end -}}
