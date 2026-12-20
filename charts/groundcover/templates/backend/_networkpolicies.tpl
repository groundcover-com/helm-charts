{{- define "networkPolicies.map" -}}
selectors:
  agent-service:
    app: {{ include "agent-service.fullname" . }}
  ai-o11y-inference:
    app: {{ include "ai-o11y-inference.fullname" . }}
  ai-o11y-service:
    app: ai-o11y-service
  autoinfra-algo:
    app: autoinfra-algo
  autoinfra-config:
    app: autoinfra-config
  autoinfra-recommendations:
    app: autoinfra-recommendations
  bucket-streamer:
    app: bucket-streamer
  clickhouse:
    app.kubernetes.io/name: clickhouse
    app.kubernetes.io/component: clickhouse
  clickhouse-proxy:
    app.kubernetes.io/name: clickhouse-proxy
  clickhouse-standby:
    app.kubernetes.io/name: clickhouse-standby
    app.kubernetes.io/component: clickhouse
  comm-hub:
    app: comm-hub
  db-manager:
    app: db-manager
  dispatch-center:
    app: dispatch-center
  export-service:
    app: export-service
  fleet-manager:
    app: fleet-manager
  ingestor:
    app.kubernetes.io/name: ingestor
  integrations-agent:
    app: integrations-agent
  investigation-service:
    app: investigation-service
  keep:
    app.kubernetes.io/name: keep
  kong:
    app.kubernetes.io/name: kong
  kong-internal:
    app.kubernetes.io/name: kong-internal
  metrics-aggregator:
    app.kubernetes.io/name: metrics-aggregator
  metrics-ingester:
    app.kubernetes.io/name: metrics-ingester
  monitors-manager:
    app.kubernetes.io/name: monitors-manager
  monitors-service:
    app: monitors-service
  opentelemetry-collector:
    app.kubernetes.io/name: opentelemetry-collector
  portal:
    app: portal
  postgresql:
    app.kubernetes.io/name: postgresql
  queue:
    app: queue
  queue-bucket-streamer:
    app: queue-bucket-streamer
  router:
    app.kubernetes.io/name: router
  sensor:
    app.kubernetes.io/name: sensor
  synthetics-worker:
    app: synthetics-worker
  temporal:
    app.kubernetes.io/name: temporal
  vector:
    app.kubernetes.io/name: vector
  victoria-metrics:
    app.kubernetes.io/name: victoria-metrics-single
  victoria-metrics-agent:
    app.kubernetes.io/name: victoria-metrics-agent
  vmagent:
    app.kubernetes.io/name: vmagent
  vmauth:
    app.kubernetes.io/name: vmauth
  vmselect:
    app.kubernetes.io/name: vmselect
egress:
  agent-service:
    block:
    - internal
    except:
    - comm-hub
    - fleet-manager
    - investigation-service
    - postgres
    - postgresql
    {{- if .Values.router.enabled }}
    - router
    {{- end }}
    - sensor
    - temporal
  ai-o11y-inference:
    block:
    - internal
    except:
    - postgres
    - postgresql
    - sensor
  ai-o11y-service:
    block:
    - internal
    except:
    - clickhouse
    - comm-hub
    - kong-internal
    - postgres
    - postgresql
    - sensor
    - vector
  autoinfra-algo:
    block:
    - internal
    except:
    - clickhouse
    - sensor
  autoinfra-config:
    block:
    - internal
    except:
    - db-manager
    - fleet-manager
    - postgres
    - postgresql
  autoinfra-recommendations:
    block:
    - internal
    except:
    - clickhouse
    - fleet-manager
    - ingestor
    - sensor
  bucket-streamer:
    block:
    - internal
    except:
    - clickhouse
    - clickhouse-standby
    - postgres
    - postgresql
  clickhouse-proxy:
    block:
    - internal
    except:
    - clickhouse
    - clickhouse-standby
  comm-hub:
    block:
    - internal
    except:
    - agent-service
    - fleet-manager
    - ingestor
    - metrics-ingester
    - postgres
    - postgresql
    {{- if .Values.router.enabled }}
    - router
    {{- end }}
    - sensor
    - temporal
  db-manager:
    block:
    - internal
    except:
    - clickhouse
    - clickhouse-standby
    - postgres
    - postgresql
    - sensor
  dispatch-center:
    block:
    - internal
    except:
    - clickhouse
    - clickhouse-proxy
    - comm-hub
    - fleet-manager
    - ingestor
    - metrics-ingester
    - monitors-service
    - postgres
    - postgresql
    - sensor
    - temporal
  export-service:
    block:
    - internal
  fleet-manager:
    block:
    - internal
    except:
    - postgres
    - postgresql
    - sensor
  ingestor:
    block:
    - internal
    except:
    - fleet-manager
    - kong-internal
    - metrics-ingester
    - vector
    - victoria-metrics-agent
  integrations-agent:
    block:
    - internal
    except:
    - fleet-manager
    - ingestor
    - kong
    - metrics-ingester
    - opentelemetry-collector
    - sensor
    - synthetics-worker
    - vector
  investigation-service:
    block:
    - internal
    except:
    - agent-service
    - comm-hub
    - ingestor
    - metrics-ingester
    - postgres
    - postgresql
    - sensor
  keep:
    block:
    - internal
    except:
    - clickhouse
    - clickhouse-proxy
    - keep
    - kubernetes-api
    - postgres
    - postgresql
    - victoria-metrics
    - vmauth
    - vmselect
  kong:
    block:
    - internal
    except:
    - fleet-manager
    - ingestor
    - kubernetes-api
    - metrics-ingester
    - monitors-service
    - portal
    - queue
    {{- if .Values.router.enabled }}
    - router
    {{- end }}
    - vector
  kong-internal:
    block:
    - internal
    except:
    - ingestor
    - kubernetes-api
    - vector
  metrics-aggregator:
    block:
    - internal
    except:
    - fleet-manager
    - kong-internal
    - metrics-ingester
    - vector
    - victoria-metrics
    - victoria-metrics-agent
    - vmagent
    - vmauth
  metrics-ingester:
    block:
    - internal
    except:
    - metrics-aggregator
  monitors-manager:
    block:
    - internal
    except:
    - clickhouse
    - clickhouse-proxy
    - keep
    - kubernetes-api
    - opentelemetry-collector
    - postgres
    - postgresql
    - vector
    - victoria-metrics
    - vmauth
    - vmselect
  monitors-service:
    block:
    - internal
    except:
    - comm-hub
    - db-manager
    - postgres
    - postgresql
    - sensor
  opentelemetry-collector:
    block:
    - internal
    except:
    - ingestor
  portal:
    block:
    - internal
    except:
    - agent-service
    - ai-o11y-inference
    - ai-o11y-service
    - autoinfra-config
    - clickhouse
    - clickhouse-proxy
    - comm-hub
    - db-manager
    - dispatch-center
    - export-service
    - fleet-manager
    - ingestor
    - integrations-agent
    - investigation-service
    - keep
    - kong
    - kubernetes-api
    - metrics-ingester
    - monitors-manager
    - monitors-service
    {{- if .Values.router.enabled }}
    - router
    {{- end }}
    - sensor
    - victoria-metrics
    - vmauth
    - vmselect
  postgresql:
    block:
    - internal
    except:
    - postgresql
  queue:
    block:
    - internal
  queue-bucket-streamer:
    block:
    - internal
    except:
    - ingestor
    - kong-internal
    - postgres
    - postgresql
  synthetics-worker:
    block:
    - internal
  temporal:
    block:
    - internal
    except:
    - postgres
    - postgresql
    - temporal
  vector:
    block:
    - internal
    except:
    - clickhouse
    - metrics-ingester
  victoria-metrics:
    block:
    - internal
{{- end -}}

{{- define "networkPolicies.requireCIDR" -}}
{{- if not (regexMatch `^([0-9]{1,3}\.){3}[0-9]{1,3}/([0-9]|[12][0-9]|3[0-2])$` (toString .cidr)) }}
{{- fail (printf "networkPolicies.%s: %q is not an IPv4 CIDR" .path (toString .cidr)) }}
{{- end }}
{{- end -}}
