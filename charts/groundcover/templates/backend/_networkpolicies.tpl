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
  autoinfra-mutator:
    app: autoinfra-mutator
  autoinfra-recommendations:
    app: autoinfra-recommendations
  bucket-streamer:
    app: bucket-streamer
  clickhouse:
    app.kubernetes.io/name: clickhouse
    app.kubernetes.io/component: clickhouse
  clickhouse-keeper:
    app: {{ include "clickhouseKeeper.fullname" (dict "root" . "nameSuffix" "clickhouse-keeper") }}
  clickhouse-proxy:
    app.kubernetes.io/name: clickhouse-proxy
  clickhouse-standby:
    app.kubernetes.io/name: clickhouse-standby
    app.kubernetes.io/component: clickhouse
  clickhouse-standby-keeper:
    app: {{ include "clickhouseKeeper.fullname" (dict "root" . "nameSuffix" "clickhouse-standby-keeper") }}
  comm-hub:
    app: comm-hub
  custom-metrics:
    app.kubernetes.io/name: custom-metrics
  db-manager:
    app: db-manager
  dispatch-center:
    app: dispatch-center
  export-service:
    app: export-service
  fleet-manager:
    app: fleet-manager
  grafana:
    app.kubernetes.io/name: grafana
  groundcover-operator:
    app.kubernetes.io/name: groundcover-operator
  ingestor:
    app.kubernetes.io/name: ingestor
  integrations-agent:
    app: integrations-agent
  investigation-service:
    app: investigation-service
  k8s-watcher:
    app: k8s-watcher
  keep:
    app.kubernetes.io/name: keep
  keep-database:
    app.kubernetes.io/component: keep-database
  keep-dedup-init:
    job-name: {{ .Release.Name }}-keep-dedup-init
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
  monitors-service-reconcile:
    app: monitors-service-reconcile
  opentelemetry-collector:
    app.kubernetes.io/name: opentelemetry-collector
  portal:
    app: portal
  postgresql:
    app.kubernetes.io/name: postgresql
  postgresql-create-dbs:
    job-name: {{ include "postgresql.primary.fullname" . }}-create-dbs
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
  temporal-namespace-setup:
    app.kubernetes.io/name: temporal-namespace-setup
  vector:
    app.kubernetes.io/name: vector
  victoria-metrics:
    app.kubernetes.io/name: victoria-metrics-single
  victoria-metrics-agent:
    app.kubernetes.io/name: victoria-metrics-agent
  vmagent:
    app.kubernetes.io/name: vmagent
  vmalert:
    app.kubernetes.io/name: vmalert
  vmauth:
    app.kubernetes.io/name: vmauth
  vminsert:
    app.kubernetes.io/name: vminsert
  vmselect:
    app.kubernetes.io/name: vmselect
  vmstorage:
    app.kubernetes.io/name: vmstorage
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
ingress:
  agent-service:
    ports: [8080]
    from:
    - comm-hub
    - investigation-service
    - portal
    {{- include "networkPolicies.scrapers" 8080 | nindent 4 }}
  ai-o11y-inference:
    ports: [8080]
    from:
    - portal
    {{- include "networkPolicies.scrapers" 8080 | nindent 4 }}
  ai-o11y-service:
    ports: [8080]
    from:
    - portal
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  autoinfra-config:
    ports: [8080]
    from:
    - portal
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  bucket-streamer:
    from:
    {{- include "networkPolicies.scrapers" 8080 | nindent 4 }}
  clickhouse:
    builtin: clickhouse
    from:
    {{- include "networkPolicies.clickhouseCallers" . | nindent 4 }}
  clickhouse-keeper:
    from:
    - name: clickhouse
      ports: [9181]
    - clickhouse-keeper
    {{- include "networkPolicies.scrapers" 9456 | nindent 4 }}
  clickhouse-proxy:
    ports: [8123, 9000]
    from:
    - dispatch-center
    - name: groundcover-operator
      ports: [9999]
    - keep
    - monitors-manager
    - portal
  clickhouse-standby:
    builtin: clickhouse-standby
    from:
    {{- include "networkPolicies.clickhouseCallers" . | nindent 4 }}
  clickhouse-standby-keeper:
    from:
    - name: clickhouse-standby
      ports: [9181]
    - clickhouse-standby-keeper
    {{- include "networkPolicies.scrapers" 9456 | nindent 4 }}
  comm-hub:
    ports: [8080]
    from:
    - agent-service
    - ai-o11y-inference
    - ai-o11y-service
    - dispatch-center
    - investigation-service
    - monitors-service
    - monitors-service-reconcile
    - portal
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  db-manager:
    ports: [8888]
    from:
    - autoinfra-config
    - monitors-service
    - portal
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  dispatch-center:
    ports: [8080]
    from:
    - portal
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  export-service:
    ports: [3001]
    from:
    - portal
  fleet-manager:
    ports: [8080]
    from:
    - agent-service
    - ai-o11y-inference
    - autoinfra-config
    - autoinfra-mutator
    - autoinfra-recommendations
    - comm-hub
    - dispatch-center
    - ingestor
    - integrations-agent
    - k8s-watcher
    - kong
    - metrics-aggregator
    - portal
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  ingestor:
    from:
    - name: agent-service
      ports: [4317, 4318]
    - name: ai-o11y-inference
      ports: [4317, 4318]
    - name: autoinfra-recommendations
      ports: [4317, 4318]
    - name: comm-hub
      ports: [4317, 4318]
    - name: dispatch-center
      ports: [4317, 4318]
    - name: integrations-agent
      ports: [4317, 4318]
    - name: investigation-service
      ports: [4317, 4318]
    - kong
    - name: kong-internal
      ports: [4318, 8026]
    - name: opentelemetry-collector
      ports: [4317, 4318]
    - name: portal
      ports: [8027]
    - name: queue-bucket-streamer
      ports: [4318, 8026]
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  integrations-agent:
    ports: [8888]
    from:
    - portal
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  investigation-service:
    ports: [8080]
    from:
    - agent-service
    - comm-hub
    - portal
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  keep:
    from:
    - keep
    - name: keep-dedup-init
      ports: [8080]
    - name: monitors-manager
      ports: [8080]
    - name: portal
      ports: [8080]
    {{- include "networkPolicies.scrapers" 8080 | nindent 4 }}
  kong-internal:
    ports: [8000]
    from:
    - ai-o11y-service
    - ingestor
    - metrics-aggregator
    - queue-bucket-streamer
    {{- include "networkPolicies.scrapers" 8100 | nindent 4 }}
  metrics-aggregator:
    ports: [8428]
    from:
    - metrics-ingester
    - vmagent
    - vmalert
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  metrics-ingester:
    ports: [8429]
    from:
    - comm-hub
    - dispatch-center
    - ingestor
    - integrations-agent
    - investigation-service
    - k8s-watcher
    - kong
    - metrics-aggregator
    - name: metrics-ingester
      namespaces: other
    - portal
    - vector
    - vmalert
    {{- include "networkPolicies.scrapers" 8429 | nindent 4 }}
  monitors-manager:
    from:
    - monitors-manager
    - name: portal
      ports: [3000]
  monitors-service:
    ports: [8080]
    from:
    - dispatch-center
    - kong
    - portal
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  opentelemetry-collector:
    ports: [4317, 4318]
    from:
    - integrations-agent
    - monitors-manager
    {{- include "networkPolicies.scrapers" 8888 | nindent 4 }}
  portal:
    ports: [9999]
    from:
    - kong
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  postgresql:
    ports: [5432]
    from:
    - agent-service
    - ai-o11y-inference
    - ai-o11y-service
    - autoinfra-config
    - bucket-streamer
    - clickhouse
    - clickhouse-standby
    - comm-hub
    - db-manager
    - dispatch-center
    - fleet-manager
    {{- if .Values.router.enabled }}
    - grafana
    {{- end }}
    - investigation-service
    - keep
    - keep-database
    {{- if .Values.router.enabled }}
    - kong
    {{- end }}
    - monitors-manager
    - monitors-service
    - monitors-service-reconcile
    - postgresql
    - postgresql-create-dbs
    - queue-bucket-streamer
    {{- if .Values.router.enabled }}
    - router
    {{- end }}
    - temporal
  queue:
    ports: [4318]
    from:
    - kong
    {{- include "networkPolicies.scrapers" 4318 | nindent 4 }}
  queue-bucket-streamer:
    from:
    {{- include "networkPolicies.scrapers" 8080 | nindent 4 }}
  {{- if .Values.router.enabled }}
  router:
    ports: [8080]
    from:
    - agent-service
    - comm-hub
    - kong
    - portal
    {{- include "networkPolicies.scrapers" 9102 | nindent 4 }}
  {{- end }}
  synthetics-worker:
    ports: [3000]
    from:
    - integrations-agent
  temporal:
    from:
    - name: agent-service
      ports: [7233]
    - name: comm-hub
      ports: [7233]
    - name: dispatch-center
      ports: [7233]
    - temporal
    - name: temporal-namespace-setup
      ports: [7233]
    {{- include "networkPolicies.scrapers" 9090 | nindent 4 }}
  vector:
    from:
    - ai-o11y-service
    - ingestor
    - integrations-agent
    - k8s-watcher
    - kong
    - kong-internal
    - metrics-aggregator
    - monitors-manager
    {{- include "networkPolicies.scrapers" 9598 | nindent 4 }}
  victoria-metrics:
    ports: [8428]
    from:
    - keep
    - metrics-aggregator
    - monitors-manager
    - portal
    {{- include "networkPolicies.scrapers" 8428 | nindent 4 }}
  victoria-metrics-agent:
    ports: [8429]
    from:
    - ingestor
    - metrics-aggregator
    {{- include "networkPolicies.scrapers" 8429 | nindent 4 }}
  vmagent:
    ports: [8429]
    from:
    - metrics-aggregator
    - metrics-ingester
    - vmauth
    {{- include "networkPolicies.scrapers" 8429 | nindent 4 }}
  vmauth:
    ports: [8427]
    from:
    - keep
    - metrics-aggregator
    - monitors-manager
    - portal
    - vmagent
    - vmalert
    - vmauth
    {{- include "networkPolicies.scrapers" 8427 | nindent 4 }}
  vminsert:
    ports: [8480]
    from:
    - vmagent
    - vmauth
    {{- include "networkPolicies.scrapers" 8480 | nindent 4 }}
  vmselect:
    ports: [8481]
    from:
    - keep
    - monitors-manager
    - portal
    - vmalert
    - vmauth
    {{- include "networkPolicies.scrapers" 8481 | nindent 4 }}
  vmstorage:
    from:
    - name: vminsert
      ports: [8400]
    - name: vmselect
      ports: [8401]
    {{- include "networkPolicies.scrapers" 8482 | nindent 4 }}
{{- end -}}

{{- define "networkPolicies.clickhouseCallers" -}}
- name: ai-o11y-service
  ports: [8123, 9000]
- name: autoinfra-algo
  ports: [8123, 9000]
- name: autoinfra-recommendations
  ports: [8123, 9000]
- name: bucket-streamer
  ports: [8123, 9000]
- name: clickhouse
  ports: [8123, 9000, 9009]
- name: clickhouse-proxy
  ports: [8123, 9000]
- name: clickhouse-standby
  ports: [8123, 9000, 9009]
- name: db-manager
  ports: [8123, 9000]
- name: dispatch-center
  ports: [8123, 9000]
- name: integrations-agent
  namespaces: other
  ports: [8123, 9000]
- name: keep
  ports: [8123, 9000]
- name: monitors-manager
  ports: [8123, 9000]
- name: portal
  ports: [8123, 9000]
- name: sensor
  namespaces: all
  ports: [8001]
- name: vector
  ports: [8123, 9000]
- name: victoria-metrics-agent
  ports: [8001]
{{- end -}}

{{- define "networkPolicies.scrapers" -}}
- name: custom-metrics
  namespaces: all
  ports: [{{ . }}]
- name: sensor
  namespaces: all
  ports: [{{ . }}]
- name: victoria-metrics-agent
  ports: [{{ . }}]
{{- end -}}

{{- define "networkPolicies.requireCIDR" -}}
{{- if not (regexMatch `^([0-9]{1,3}\.){3}[0-9]{1,3}/([0-9]|[12][0-9]|3[0-2])$` (toString .cidr)) }}
{{- fail (printf "networkPolicies.%s: %q is not an IPv4 CIDR" .path (toString .cidr)) }}
{{- end }}
{{- end -}}
