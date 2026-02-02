# 🚀 Kubernetes Migration Project

**Objective**: Migrate an existing application deployed with Docker Compose to a locally-hosted **Kubernetes** environment, following best practices for scalability, security, and observability.

---

## 📋 Table of Contents

1. [Project Architecture](#-project-architecture)
2. [Directory Structure](#-directory-structure)
3. [Quick Start](#-quick-start)
4. [Key Components](#-key-components)
5. [Technology Stack](#-technology-stack)
6. [Deployment](#-deployment)
7. [Monitoring & Observability](#-monitoring--observability)
8. [Security](#-security)

---

## 🏗️ Project Architecture

This project integrates a complete **cloud-native** architecture:

```
┌─────────────────────────────────────────────────────┐
│         Kubernetes Cluster (Local)                  │
├─────────────────────────────────────────────────────┤
│                                                     │
│  ┌───────────────────────────────────────────┐      │
│  │     Nginx Ingress Controller              │      │
│  │  (Traffic Management & Routing)           │      │
│  └──────────────────┬────────────────────────┘      │
│                     │                               │
│     ┌───────────────┼───────────────┐               │
│     │               │               │               │
│  ┌──▼──┐        ┌──▼──┐        ┌────▼───┐           │
│  │Back │        │Front│        │Keycloak│           │
│  │End  │        │End  │        │(Auth)  │           │
│  └─────┘        └─────┘        └────────┘           │
│     │               │                               │
│  ┌──▼───────────────▼──┐                            │
│  │   Monitoring Stack   │                           │
│  │ (Prometheus,Grafana) │                           │
│  └──────────────────────┘                           │
│                                                     │
│  ┌──────────────────────────────────────┐           │
│  │    Observability & Logs              │           │
│  │ (Tempo, Loki, Alloy)                 │           │
│  └──────────────────────────────────────┘           │
│                                                     │
└─────────────────────────────────────────────────────┘
```

---

## 📂 Directory Structure

```
.
├── 📦 app/                              # Dockerized application
│   ├── back/                           # Backend (Express + OpenTelemetry)
│   │   ├── server.js                   # Express Server (Port 3000)
│   │   ├── instrumentation.js          # OpenTelemetry Configuration
│   │   ├── metrics.js                  # Application Metrics
│   │   ├── requestLogger.js            # Request Logging
│   │   ├── cpuWorker.js                # Worker Threads
│   │   ├── Dockerfile                  # Backend Docker Image
│   │   └── package.json                # Dependencies
│   │
│   ├── front/                          # Frontend (Angular 19)
│   │   ├── src/
│   │   │   ├── main.ts                 # Entry Point
│   │   │   ├── otel-init.ts            # Client-side OpenTelemetry
│   │   │   └── app/                    # Angular Components
│   │   ├── Dockerfile                  # Frontend Docker Image
│   │   ├── angular.json                # Angular Configuration
│   │   ├── package.json                # Dependencies (Node, Angular, Material)
│   │   └── tsconfig.json               # TypeScript Configuration
│   │
│   ├── docker-compose.yml              # Docker Configuration
│   └── docker-compose.corrupted.yml    # Corrupted Config for Demo
│
├── 🛠️ infra/                            # Kubernetes Infrastructure
│   ├── back/                           # Backend Deployment
│   │   ├── helm-chart/                 # Custom Helm Chart
│   │   └── argocd/                     # ArgoCD Configuration
│   │
│   ├── front/                          # Frontend Deployment
│   │   ├── helm-chart/                 # Custom Helm Chart
│   │   └── argocd/                     # ArgoCD Configuration
│   │
│   ├── monitoring/                     # Monitoring Stack
│   │   ├── prometheus/                 # Metrics Scraping
│   │   ├── grafana/                    # Visualization
│   │   ├── tempo/                      # Distributed Tracing
│   │   ├── alloy/                      # Log & Trace Collection
│   │   └── alertmanager/               # Alert Management
│   │
│   ├── nginx-ingress/                  # Ingress Controller
│   ├── metallb-config/                 # Load Balancer (metallb)
│   └── metallb-install/                # metallb Installation
│
├── 🔗 infra-app-of-apps/                # ArgoCD Hub (GitOps)
│   ├── bootstrap/                      # ArgoCD Bootstrap
│   │   └── root.yml                    # App of Apps Pattern
│   │
│   ├── argocd-apps/                    # Application Definitions
│   │   ├── back.yaml                   # Backend Deployment
│   │   ├── front.yaml                  # Frontend Deployment
│   │   ├── keycloak.yaml               # Authentication/Authorization
│   │   ├── prometheus.yaml             # Monitoring
│   │   ├── grafana.yaml                # Visualization
│   │   ├── tempo.yaml                  # Tracing
│   │   ├── alloy.yaml                  # Data Collection
│   │   ├── nginx-ingress.yaml          # Ingress Controller
│   │   ├── sealed-secrets.yaml         # Secret Management
│   │   └── local-path-provisioner.yaml # Storage
│   │
│   ├── argocd-config/                  # ArgoCD Configuration
│   │   ├── cm.yaml                     # ConfigMap
│   │   ├── rbac-cm.yaml                # RBAC Permissions
│   │   └── ingress.yaml                # ArgoCD Access
│   │
│   ├── keycloak/                       # Centralized Authentication
│   │   ├── helm-chart/
│   │   └── secrets/
│   │
│   └── keycloak-configurator/          # Keycloak Auto-Configuration
│       └── helm-chart/
│
├── ⚙️ cluster-config/                   # K8s Cluster Configuration
│   ├── argoCD/
│   │   └── ingress.yaml                # ArgoCD Ingress
│   │
│   ├── priority-class/                 # Pod Priority Classes
│   │   └── priority-classes.yaml
│   │
│   └── pv/                             # Persistent Volumes
│       └── prometheus/                 # Prometheus Storage
│
├── 📚 custom-charts/                    # Custom Helm Charts
│   ├── back/                           # Backend Chart
│   │   ├── templates/
│   │   │   ├── deployment.yaml         # Deployment
│   │   │   ├── service.yaml            # K8s Service
│   │   │   └── ingress.yaml            # HTTP Route
│   │   └── values.yaml                 # Configuration
│   │
│   └── front/                          # Frontend Chart
│       ├── templates/
│       └── values.yaml
│
├── 🔐 scripts/                          # Installation/Configuration Scripts
│   ├── install_local_path_provisioner.sh
│   ├── setup_https_noip.sh             # HTTPS with NoIP
│   ├── setup_internal_mtls.sh           # Internal mTLS
│   │
│   ├── argocd/                         # ArgoCD Scripts
│   │   ├── install_argocd.sh           # Installation
│   │   ├── configure_insecure_argocd.sh
│   │   ├── expose_argocd.sh
│   │   ├── setup_private_repo_with_argocd.sh
│   │   └── update_target_branch.sh
│   │
│   └── tls/                            # TLS/Certificate Scripts
│       └── generate_cert.sh
│
└── 📄 README.md                         # README
```

---

## 🚀 Quick Start

### Prerequisites

- **Docker** & **Docker Compose** for local development
- **Kubernetes** 1.28+ (K3s, Kind, or Minikube)
- **Helm** 3.x
- **ArgoCD** for GitOps
- **kubectl** for cluster management

### Local Development (Docker Compose)

```bash
# Start the application locally
cd app/
docker-compose up -d

# Access Services
# Frontend: http://localhost:4200
# Backend: http://localhost:3000
```

### Kubernetes Deployment

```bash
# 1. Install ArgoCD
./scripts/argocd/install_argocd.sh

# 2. Expose ArgoCD
./scripts/argocd/expose_argocd.sh

# 3. Bootstrap applications via GitOps
kubectl apply -f infra-app-of-apps/bootstrap/root.yml

# 4. Check application status
argocd app list
argocd app sync back front
```

---

## 🔧 Key Components

### 🎯 Backend (Express.js)

- **Language**: Node.js
- **Port**: 3000
- **Features**:
  - REST API (Express)
  - OpenTelemetry for distributed tracing
  - Native Prometheus metrics
  - Centralized logging (Winston)
  - Worker threads for CPU-intensive tasks

### 🎨 Frontend (Angular 19)

- **Language**: TypeScript/Angular
- **Port**: 4200
- **Dependencies**:
  - Angular Material for UI
  - RxJS for reactivity
  - OpenTelemetry for client-side tracing
  - dotenv for configuration

### 🔒 Authentication (Keycloak)

- Centralized identity management
- OAuth2 / OIDC
- Auto-configuration via `keycloak-configurator`

### 📊 Monitoring & Observability

| Component | Role |
|-----------|------|
| **Prometheus** | Scrape system & application metrics |
| **Grafana** | Visualization dashboards |
| **Tempo** | Distributed tracing (OpenTelemetry traces) |
| **Alloy** | Collection agent (logs, traces, metrics) |
| **AlertManager** | Alert management |

### 🌐 Ingress & Networking

- **Nginx Ingress Controller**: HTTP/HTTPS routing
- **MetalLB**: Load Balancer for on-premises environment
- **Local Path Provisioner**: Persistent storage

---

## 📦 Stack Technologique

### Backend
```json
{
  "runtime": "Node.js",
  "framework": "Express 5.1.0",
  "observability": [
    "@opentelemetry/api",
    "@opentelemetry/sdk-node",
    "@opentelemetry/exporter-trace-otlp-http",
    "@opentelemetry/exporter-metrics-otlp-http"
  ],
  "logging": "Winston 3.17.0",
  "middleware": ["CORS", "Body Parser"]
}
```

### Frontend
```json
{
  "framework": "Angular 19.2.0",
  "language": "TypeScript 5.7.2",
  "ui": "@angular/material 19.2.17",
  "observability": [
    "@opentelemetry/sdk-trace-web",
    "@opentelemetry/instrumentation-fetch",
    "@opentelemetry/instrumentation-user-interaction"
  ],
  "testing": ["Jasmine", "Karma"]
}
```

### Infrastructure
- **Containerization** : Docker
- **Orchestration** : Kubernetes
- **IaC** : Helm Charts & YAML manifests
- **GitOps** : ArgoCD
- **Monitoring** : Prometheus + Grafana + Tempo

---

## 🚢 Deployment

### GitOps Process (Recommended)

1. **Modify** files in `infra-app-of-apps/`
2. **Commit & Push** to Git repository
3. **ArgoCD** automatically detects changes
4. **Automatic synchronization** of deployments

### Helm Charts

```bash
# Deploy Backend
helm install back ./custom-charts/back

# Deploy Frontend
helm install front ./custom-charts/front

# List releases
helm list

# Update
helm upgrade back ./custom-charts/back
```

---

## 📊 Monitoring & Observability

### Access Dashboards

```bash
# Prometheus
kubectl port-forward -n monitoring svc/prometheus-server 9090:80

# Grafana
kubectl port-forward -n monitoring svc/grafana 3000:80

# Tempo (Tracing)
kubectl port-forward -n monitoring svc/tempo 3100:3100

# ArgoCD
kubectl port-forward -n argocd svc/argocd-server 8080:443
```

### Available Metrics

- **HTTP Requests**: latency, rate, errors
- **CPU/Memory Usage**: per pod and node
- **Distributed Traces**: via OpenTelemetry
- **Centralized Logs**: collected by Alloy

---

## 🔐 Security

### Implementation

✅ **RBAC**: Role-Based Access Control
✅ **Secrets**: Secure management via Sealed Secrets
✅ **Resource Limits**: Definition of requests & limits
✅ **mTLS**: Internal encryption (optional)
✅ **Network Policies**: Network traffic restriction
✅ **Priority Classes**: Critical pod scheduling
✅ **Health Checks**: Liveness & Readiness probes

### TLS Certificates

```bash
# Generate self-signed certificates
./scripts/tls/generate_cert.sh

# Setup HTTPS with NoIP
./scripts/setup_https_noip.sh
```

---

## 📝 Useful Commands

See [tuto/cmd_reminder.md](tuto/cmd_reminder.md) for a complete command reference.

```bash
# View ArgoCD applications
argocd app list

# Synchronize an application
argocd app sync back

# View pod logs
kubectl logs -f deployment/back-app

# Access a pod
kubectl exec -it deployment/back-app -- /bin/bash
```

---

## 📖 Documentation

- **Complete Project**: See [documentation/T-CLO-902_project.pdf](documentation/T-CLO-902_project.pdf)
- **K8s Commands**: [tuto/cmd_reminder.md](tuto/cmd_reminder.md)
- **Helm values**: Each chart includes a commented `values.yaml`

---

## 🎯 Key Project Points

| Aspect | Description |
|--------|-------------|
| **Migration** | Docker Compose → Kubernetes |
| **Cloud-Native** | 12-factor app compliance |
| **Scalability** | Configurable replicas, HPA possible |
| **Observability** | Tracing, metrics, centralized logs |
| **Security** | RBAC, Secrets, mTLS, Network Policies |
| **GitOps** | ArgoCD for automatic synchronization |
| **High Availability** | Redundancy, pod affinity |
| **Development** | Docker Compose for local, K8s for production |

---

## 📞 Support

For more information, see:
- Project documentation: `documentation/`
- Installation scripts: `scripts/`
- Commands reference: `tuto/cmd_reminder.md`

---

**Last Updated**: February 2026
