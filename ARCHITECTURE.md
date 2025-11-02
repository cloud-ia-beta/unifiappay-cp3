# 🏗️ Arquitetura - UniFIAP Pay

## 📐 Visão Geral da Arquitetura

```
┌────────────────────────────────────────────────────────────────────────┐
│                         KUBERNETES CLUSTER                             │
│                         Namespace: unifiappay                          │
│                                                                        │
│  ┌────────────────────────────────────────────────────────────────┐    │
│  │                     DEPLOYMENTS                                │    │
│  │                                                                │    │
│  │  ┌──────────────────┐         ┌──────────────────┐             │    │
│  │  │  PostgreSQL DB   │◄────────┤  UniFIAP Pay API │             │    │
│  │  │   (1 replica)    │         │   (3 replicas)   │             │    │
│  │  │                  │         │                  │             │    │
│  │  │  Port: 5432      │         │  Port: 5000      │             │    │
│  │  │  PVC: 5Gi        │         │  PVC: 2Gi (logs) │             │    │
│  │  │                  │         │                  │             │    │
│  │  │ Resources:       │         │ Resources:       │             │    │
│  │  │  CPU: 250m-1000m │         │  CPU: 250m-1000m │             │    │
│  │  │  Mem: 512Mi-1Gi  │         │  Mem: 256Mi-512Mi│             │    │
│  │  └──────────────────┘         └──────────────────┘             │    │
│  │           │                            │                       │    │
│  └───────────┼────────────────────────────┼───────────────────────┘    │
│              │                            │                            │
│  ┌───────────▼────────────────────────────▼───────────────────────┐    │
│  │                        SERVICES                                │    │
│  │                                                                │    │
│  │  ┌──────────────────────────────────────────────────────────┐  │    │
│  │  │  postgres-service (ClusterIP)                            │  │    │
│  │  │  Internal: 5432                                          │  │    │
│  │  └──────────────────────────────────────────────────────────┘  │    │
│  │                                                                │    │
│  │  ┌──────────────────────────────────────────────────────────┐  │    │
│  │  │  unifiappay-api-service (NodePort)                       │  │    │
│  │  │  Internal: 80 → External: 30080                          │  │    │
│  │  └──────────────────────────────────────────────────────────┘  │    │
│  │                                                                │    │
│  │  ┌──────────────────────────────────────────────────────────┐  │    │
│  │  │  unifiappay-api-headless (ClusterIP: None)               │  │    │
│  │  │  Service Discovery                                       │  │    │
│  │  └──────────────────────────────────────────────────────────┘  │    │
│  └────────────────────────────────────────────────────────────────┘    │
│                                                                        │
│  ┌────────────────────────────────────────────────────────────────┐    │
│  │                  PERSISTENT STORAGE                            │    │
│  │                                                                 │    │
│  │  ┌────────────────────┐         ┌────────────────────┐         │    │
│  │  │  postgres-pv       │         │  app-logs-pv       │         │    │
│  │  │  Capacity: 5Gi     │         │  Capacity: 2Gi     │         │    │
│  │  │  AccessMode: RWO   │         │  AccessMode: RWX   │         │    │
│  │  │  HostPath:         │         │  HostPath:         │         │    │
│  │  │  /mnt/data/postgres│         │  /mnt/data/app-logs│         │    │
│  │  └────────────────────┘         └────────────────────┘         │    │
│  └─────────────────────────────────────────────────────────────────┘    │
│                                                                          │
│  ┌─────────────────────────────────────────────────────────────────┐    │
│  │                   CONFIGURATION                                 │    │
│  │                                                                 │    │
│  │  ConfigMaps:                    Secrets:                       │    │
│  │  ├─ unifiappay-config           ├─ db-credentials              │    │
│  │  └─ audit-scripts               └─ api-secrets                 │    │
│  └─────────────────────────────────────────────────────────────────┘    │
│                                                                          │
│  ┌─────────────────────────────────────────────────────────────────┐    │
│  │                   WORKLOADS                                     │    │
│  │                                                                 │    │
│  │  ┌──────────────────────┐  ┌──────────────────────┐            │    │
│  │  │  Job (Manual)        │  │  CronJob (Daily 2AM) │            │    │
│  │  │  audit-compliance    │  │  audit-daily         │            │    │
│  │  └──────────────────────┘  └──────────────────────┘            │    │
│  │                                                                 │    │
│  │  ┌──────────────────────────────────────────────────────────┐  │    │
│  │  │  DaemonSet: monitoring-daemon                            │  │    │
│  │  │  Runs on: ALL nodes                                      │  │    │
│  │  │  Purpose: Monitoring & Metrics Collection                │  │    │
│  │  └──────────────────────────────────────────────────────────┘  │    │
│  └─────────────────────────────────────────────────────────────────┘    │
│                                                                          │
│  ┌─────────────────────────────────────────────────────────────────┐    │
│  │                   SECURITY & POLICIES                           │    │
│  │                                                                 │    │
│  │  RBAC:                          Policies:                      │    │
│  │  ├─ ServiceAccounts (2)         ├─ NetworkPolicy              │    │
│  │  ├─ Roles (2)                   ├─ PodDisruptionBudget        │    │
│  │  └─ RoleBindings (2)            └─ SecurityContexts           │    │
│  │                                                                 │    │
│  │  Auto-Scaling:                                                 │    │
│  │  └─ HPA (min: 3, max: 10 replicas)                            │    │
│  └─────────────────────────────────────────────────────────────────┘    │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘

                                    │
                                    ▼
                        
              ┌─────────────────────────────┐
              │   External Access           │
              │                             │
              │   Minikube IP: xxx.xxx.xxx  │
              │   NodePort: 30080           │
              │                             │
              │   http://IP:30080/health    │
              │   http://IP:30080/api/...   │
              └─────────────────────────────┘
```

---

## 🔄 Fluxo de Requisição

```
┌─────────┐
│ Cliente │
└────┬────┘
     │
     │ HTTP Request
     │
     ▼
┌─────────────────────────────┐
│  Minikube IP:30080          │
│  (NodePort Service)         │
└────────────┬────────────────┘
             │
             │ Forward to ClusterIP
             │
             ▼
┌─────────────────────────────┐
│  unifiappay-api-service     │
│  (Load Balancer)            │
└────────────┬────────────────┘
             │
             │ Round-robin
             │
     ┌───────┴───────┬─────────┐
     │               │         │
     ▼               ▼         ▼
┌─────────┐    ┌─────────┐  ┌─────────┐
│ API     │    │ API     │  │ API     │
│ Pod 1   │    │ Pod 2   │  │ Pod 3   │
└────┬────┘    └────┬────┘  └────┬────┘
     │              │            │
     └──────────────┼────────────┘
                    │
                    │ Database Query
                    │
                    ▼
        ┌────────────────────────┐
        │  postgres-service      │
        │  (ClusterIP)           │
        └───────────┬────────────┘
                    │
                    ▼
        ┌────────────────────────┐
        │  PostgreSQL Pod        │
        │  (Persistent Storage)  │
        └────────────────────────┘
```

---

## 🔐 Security Layers

```
┌────────────────────────────────────────────────────────────┐
│                    SECURITY LAYERS                          │
├────────────────────────────────────────────────────────────┤
│                                                             │
│  Layer 1: Network Security                                 │
│  ┌──────────────────────────────────────────────────────┐  │
│  │ • NetworkPolicy (Ingress/Egress rules)               │  │
│  │ • Custom Docker Network (172.20.0.0/16)              │  │
│  │ • Internal ClusterIP for Database                    │  │
│  │ • NodePort only for API (30080)                      │  │
│  └──────────────────────────────────────────────────────┘  │
│                                                             │
│  Layer 2: Container Security                               │
│  ┌──────────────────────────────────────────────────────┐  │
│  │ • Non-root user (UID 1001)                           │  │
│  │ • Minimal base image (python:3.11-slim)              │  │
│  │ • No privileged containers                           │  │
│  │ • Read-only root filesystem                          │  │
│  │ • Drop ALL capabilities                              │  │
│  └──────────────────────────────────────────────────────┘  │
│                                                             │
│  Layer 3: Pod Security                                     │
│  ┌──────────────────────────────────────────────────────┐  │
│  │ • runAsNonRoot: true                                 │  │
│  │ • runAsUser: 1001                                    │  │
│  │ • fsGroup: 1001                                      │  │
│  │ • seccompProfile: RuntimeDefault                     │  │
│  │ • allowPrivilegeEscalation: false                    │  │
│  └──────────────────────────────────────────────────────┘  │
│                                                             │
│  Layer 4: Access Control                                   │
│  ┌──────────────────────────────────────────────────────┐  │
│  │ • RBAC enabled                                       │  │
│  │ • ServiceAccounts per workload                       │  │
│  │ • Roles with least privilege                        │  │
│  │ • RoleBindings explicit                              │  │
│  └──────────────────────────────────────────────────────┘  │
│                                                             │
│  Layer 5: Secret Management                                │
│  ┌──────────────────────────────────────────────────────┐  │
│  │ • Kubernetes Secrets (base64)                        │  │
│  │ • No hardcoded credentials                           │  │
│  │ • Environment variable injection                     │  │
│  │ • Separate secrets per purpose                       │  │
│  └──────────────────────────────────────────────────────┘  │
│                                                             │
│  Layer 6: Resource Management                              │
│  ┌──────────────────────────────────────────────────────┐  │
│  │ • CPU/Memory limits enforced                         │  │
│  │ • Resource requests defined                          │  │
│  │ • PodDisruptionBudget (min 2 pods)                   │  │
│  │ • Auto-scaling (HPA) configured                      │  │
│  └──────────────────────────────────────────────────────┘  │
│                                                             │
└────────────────────────────────────────────────────────────┘
```

---

## 📊 Data Flow - Pagamento PIX

```
┌──────────┐
│ Cliente  │
└─────┬────┘
      │
      │ POST /api/v1/pix/payment
      │ { "pix_key": "...", "amount": 150.00 }
      │
      ▼
┌────────────────────────────────────────┐
│  API Pod (unifiappay-api)              │
│                                        │
│  1. Validação de Input                │
│     ├─ pix_key obrigatório            │
│     └─ amount > 0                     │
│                                        │
│  2. Geração de UUID                   │
│     └─ transaction_id                 │
│                                        │
│  3. Log de Aplicação                  │
│     └─ "Transação PIX criada: {id}"   │
└───────────────┬────────────────────────┘
                │
                │ INSERT INTO transactions
                │
                ▼
┌────────────────────────────────────────┐
│  PostgreSQL Pod                        │
│                                        │
│  1. Tabela: transactions               │
│     ├─ INSERT transaction record      │
│     └─ RETURNING *                    │
│                                        │
│  2. Tabela: audit_log                 │
│     ├─ INSERT audit record            │
│     └─ action: 'CREATE'               │
│                                        │
│  3. Commit Transaction                │
│                                        │
│  4. Persistência em PV (5Gi)          │
│     └─ /var/lib/postgresql/data       │
└───────────────┬────────────────────────┘
                │
                │ Success Response
                │
                ▼
┌────────────────────────────────────────┐
│  API Pod                               │
│                                        │
│  1. Log de Sucesso                    │
│     └─ "Auditoria registrada"         │
│                                        │
│  2. Preparar Response JSON            │
│     └─ 201 Created                    │
└───────────────┬────────────────────────┘
                │
                │ Response
                │
                ▼
┌──────────────────────────────────────┐
│  Cliente                              │
│                                       │
│  {                                    │
│    "transaction_id": "uuid...",       │
│    "status": "PENDING",               │
│    "created_at": "2024-11-02T..."     │
│  }                                    │
└───────────────────────────────────────┘
```

---

## 🔄 Auto-Scaling Behavior (HPA)

```
┌────────────────────────────────────────────────────────────┐
│              HORIZONTAL POD AUTOSCALER                      │
└────────────────────────────────────────────────────────────┘

Initial State (3 replicas):
┌─────┐  ┌─────┐  ┌─────┐
│Pod 1│  │Pod 2│  │Pod 3│
└─────┘  └─────┘  └─────┘
CPU: 30%   CPU: 30%   CPU: 30%  ◄─── Normal Load


High Load (CPU > 70%):
┌─────┐  ┌─────┐  ┌─────┐
│Pod 1│  │Pod 2│  │Pod 3│
└─────┘  └─────┘  └─────┘
CPU: 85%   CPU: 85%   CPU: 85%  ◄─── Traffic Spike

                │
                │ HPA Detects High CPU
                ▼

Scaling Up (add 2 pods):
┌─────┐  ┌─────┐  ┌─────┐  ┌─────┐  ┌─────┐
│Pod 1│  │Pod 2│  │Pod 3│  │Pod 4│  │Pod 5│
└─────┘  └─────┘  └─────┘  └─────┘  └─────┘
CPU: 50%   CPU: 50%   CPU: 50%   CPU: 50%   CPU: 50%

                │
                │ Load Decreases
                ▼

Scaling Down (remove excess):
┌─────┐  ┌─────┐  ┌─────┐
│Pod 1│  │Pod 2│  │Pod 3│
└─────┘  └─────┘  └─────┘
CPU: 30%   CPU: 30%   CPU: 30%  ◄─── Back to Normal


Constraints:
• Min Replicas: 3
• Max Replicas: 10
• CPU Target: 70%
• Memory Target: 80%
• Scale Up Policy: 100% per 30s
• Scale Down Policy: 50% per 60s
• Stabilization Window: 300s (down), 60s (up)
```

---

## 🕐 Scheduled Jobs Flow

```
┌────────────────────────────────────────────────────────────┐
│                    AUDIT JOBS                               │
└────────────────────────────────────────────────────────────┘

Daily CronJob (0 2 * * *):
┌────────────────────────────────────────────────────────────┐
│                                                             │
│  Every day at 2:00 AM                                      │
│         │                                                   │
│         ▼                                                   │
│  ┌─────────────────────┐                                   │
│  │ Create Job Pod      │                                   │
│  └──────────┬──────────┘                                   │
│             │                                               │
│             ▼                                               │
│  ┌─────────────────────┐                                   │
│  │ Run Audit Script    │                                   │
│  │ • Check suspicious  │                                   │
│  │ • Validate integrity│                                   │
│  │ • Generate report   │                                   │
│  └──────────┬──────────┘                                   │
│             │                                               │
│             ▼                                               │
│  ┌─────────────────────┐                                   │
│  │ Complete (Success)  │                                   │
│  │ Keep last 5 jobs    │                                   │
│  └─────────────────────┘                                   │
│                                                             │
└────────────────────────────────────────────────────────────┘

Manual Job Execution:
┌────────────────────────────────────────────────────────────┐
│                                                             │
│  kubectl create job --from=cronjob/audit-daily manual-1   │
│         │                                                   │
│         ▼                                                   │
│  Immediate execution                                        │
│  (Same process as CronJob)                                 │
│                                                             │
└────────────────────────────────────────────────────────────┘
```

---

## 📡 Monitoring DaemonSet Distribution

```
┌────────────────────────────────────────────────────────────┐
│              KUBERNETES CLUSTER                             │
└────────────────────────────────────────────────────────────┘

Node 1 (Control Plane):
┌────────────────────────────────────────┐
│  Control Plane Components              │
│  ├─ kube-apiserver                     │
│  ├─ kube-scheduler                     │
│  └─ etcd                               │
│                                        │
│  + DaemonSet Pod: monitoring-daemon-1  │
│    └─ Monitors this node               │
└────────────────────────────────────────┘

Node 2 (Worker):
┌────────────────────────────────────────┐
│  Application Workloads                 │
│  ├─ unifiappay-api-pod-1              │
│  ├─ unifiappay-api-pod-2              │
│  └─ postgres-pod-1                    │
│                                        │
│  + DaemonSet Pod: monitoring-daemon-2  │
│    └─ Monitors this node               │
└────────────────────────────────────────┘

Node 3 (Worker):
┌────────────────────────────────────────┐
│  Application Workloads                 │
│  └─ unifiappay-api-pod-3              │
│                                        │
│  + DaemonSet Pod: monitoring-daemon-3  │
│    └─ Monitors this node               │
└────────────────────────────────────────┘

DaemonSet ensures:
✓ One pod per node
✓ Automatic deployment on new nodes
✓ Node-level monitoring
✓ Resource usage tracking
```

---

## 🔁 Pod Lifecycle with Init Container

```
┌────────────────────────────────────────────────────────────┐
│         API POD LIFECYCLE                                   │
└────────────────────────────────────────────────────────────┘

Phase 1: Pending
┌─────────────────────┐
│  Pod Created        │
└──────────┬──────────┘
           │
           ▼
Phase 2: Init Container
┌─────────────────────┐
│  wait-for-db        │
│  (BusyBox)          │
│                     │
│  Checks:            │
│  nc -z postgres 5432│
│                     │
│  Status: Running    │
└──────────┬──────────┘
           │
           │ Database Ready?
           │ ┌─── NO ─────► Wait 2s, retry
           │ │
           ▼ ▼
          YES
           │
           ▼
Phase 3: Main Container
┌─────────────────────┐
│  API Container      │
│  (Python/Flask)     │
│                     │
│  1. Load env vars   │
│  2. Connect to DB   │
│  3. Start Gunicorn  │
│                     │
│  Status: Running    │
└──────────┬──────────┘
           │
           ▼
Phase 4: Probes
┌─────────────────────┐
│  Startup Probe      │  ◄─── First check
│  12 attempts @ 5s   │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│  Readiness Probe    │  ◄─── Ready for traffic?
│  Every 5s           │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│  Liveness Probe     │  ◄─── Still alive?
│  Every 10s          │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│  Pod Ready          │
│  Receiving Traffic  │
└─────────────────────┘
```

---

## 📦 Storage Architecture

```
┌────────────────────────────────────────────────────────────┐
│              PERSISTENT STORAGE                             │
└────────────────────────────────────────────────────────────┘

Host Machine (Minikube VM):
┌────────────────────────────────────────┐
│  /mnt/data/                            │
│  ├── postgres/                         │
│  │   ├── pgdata/                       │
│  │   │   ├── base/                     │
│  │   │   ├── pg_wal/                   │
│  │   │   └── ...                       │
│  │   └── [5 Gi]                        │
│  │                                     │
│  └── app-logs/                         │
│      ├── access.log                    │
│      ├── error.log                     │
│      └── [2 Gi]                        │
└────────────────────────────────────────┘
         │                    │
         │                    │
    PV: postgres-pv      PV: app-logs-pv
         │                    │
         ▼                    ▼
┌─────────────────┐  ┌─────────────────┐
│ PVC:            │  │ PVC:            │
│ postgres-pvc    │  │ app-logs-pvc    │
│ 5Gi RWO         │  │ 2Gi RWX         │
└────────┬────────┘  └────────┬────────┘
         │                    │
         ▼                    ▼
┌─────────────────┐  ┌─────────────────┐
│ PostgreSQL Pod  │  │ API Pod 1       │
│ Mount:          │  │ API Pod 2       │
│ /var/lib/       │  │ API Pod 3       │
│ postgresql/data │  │ Mount: /app/logs│
└─────────────────┘  └─────────────────┘

RWO = ReadWriteOnce (single node)
RWX = ReadWriteMany (multiple nodes)
```

---

**UniFIAP Pay Architecture - Version 1.0.0** 🏗️
