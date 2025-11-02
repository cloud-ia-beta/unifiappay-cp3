# 🏦 UniFIAP Pay - Sistema de Pagamentos PIX

![Status](https://img.shields.io/badge/status-production--ready-green)
![Docker](https://img.shields.io/badge/docker-ready-blue)
![Kubernetes](https://img.shields.io/badge/kubernetes-deployed-blue)
![Security](https://img.shields.io/badge/security-hardened-red)

## 📋 Sobre o Projeto

**UniFIAP Pay** é uma fintech homologada pelo Banco Central, especializada em transações via PIX. Este projeto implementa uma API de pagamentos containerizada com Docker e orquestrada com Kubernetes, seguindo as melhores práticas de segurança e compliance.

### 🎯 Objetivos

- ✅ Containerização segura com Docker (multi-stage builds)
- ✅ Publicação de imagens no Docker Hub
- ✅ Implantação em Kubernetes (Minikube/Kind)
- ✅ Configuração de redes e volumes persistentes
- ✅ Gerenciamento de workloads (Deployments, Jobs, DaemonSets)
- ✅ Práticas de segurança (RBAC, Security Contexts, Network Policies)
- ✅ Monitoramento e auditoria automatizada

### 📸 Prévia do Projeto

<table>
  <tr>
    <td align="center">
      <img src="./img/01-docker-compose-ps.png" width="400px" alt="Docker Compose"/>
      <br />
      <sub><b>Docker Compose Rodando</b></sub>
    </td>
    <td align="center">
      <img src="./img/05-kubectl-get-all.png" width="400px" alt="Kubernetes Resources"/>
      <br />
      <sub><b>Recursos Kubernetes</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center">
      <img src="./img/12-dockerhub-repository.png" width="400px" alt="Docker Hub"/>
      <br />
      <sub><b>Imagem no Docker Hub</b></sub>
    </td>
    <td align="center">
      <img src="./img/03-api-create-payment.png" width="400px" alt="API Payment"/>
      <br />
      <sub><b>API Criando Pagamento PIX</b></sub>
    </td>
  </tr>
</table>

> 💡 Veja mais screenshots na seção [📸 Screenshots e Evidências](#-screenshots-e-evidências) ao final deste documento.

---

## 📁 Estrutura do Projeto

```
cp3/
├── src/                          # Código fonte da aplicação
│   ├── app.py                    # API Flask de pagamentos PIX
│   └── requirements.txt          # Dependências Python
├── docker/                       # Configurações Docker
│   ├── Dockerfile                # Multi-stage build otimizado
│   ├── docker-compose.yml        # Orquestração local
│   ├── init-db.sql               # Script de inicialização do BD
│   ├── build-and-push.sh         # Script de build e publicação
│   └── .env.example              # Exemplo de variáveis de ambiente
├── k8s/                          # Manifests Kubernetes
│   ├── 00-namespace.yaml         # Namespace unifiappay
│   ├── 01-configmap.yaml         # ConfigMaps da aplicação
│   ├── 02-secrets.yaml           # Secrets (credenciais)
│   ├── 03-persistentvolumes.yaml # PV/PVC para persistência
│   ├── 04-deployment-postgres.yaml # Deployment PostgreSQL
│   ├── 05-deployment-api.yaml    # Deployment da API
│   ├── 06-services.yaml          # Services (ClusterIP, NodePort)
│   ├── 07-rbac.yaml              # RBAC (ServiceAccounts, Roles)
│   ├── 08-jobs-cronjobs.yaml     # Jobs de auditoria
│   ├── 09-daemonset.yaml         # DaemonSet de monitoramento
│   ├── 10-additional-resources.yaml # HPA, NetworkPolicy, PDB
│   ├── deploy.sh                 # Script de deployment
│   └── cleanup.sh                # Script de limpeza
├── test-api.sh                   # Suite de testes da API
├── .gitignore                    # Arquivos ignorados pelo Git
└── README.md                     # Esta documentação
```

---

## 🚀 Quick Start

### Pré-requisitos

- Docker 20.10+
- Kubernetes (Minikube ou Kind)
- kubectl
- Git

### 1️⃣ Clone o Repositório

```bash
git clone https://github.com/seuusuario/cp3.git
cd cp3
```

### 2️⃣ Build e Teste Local com Docker

```bash
# Copiar arquivo de exemplo de variáveis
cp docker/.env.example docker/.env

# Editar variáveis conforme necessário
# vim docker/.env

# Subir ambiente com Docker Compose
cd docker
docker-compose up -d

# Verificar status
docker-compose ps

# Testar API
curl http://localhost:5000/health
```

### 3️⃣ Build e Publicação da Imagem

```bash
# Dar permissão de execução ao script
chmod +x docker/build-and-push.sh

# Configurar variáveis (ajuste conforme seu Docker Hub)
export DOCKER_USERNAME="seuusuario"
export IMAGE_TAG="1.0.0"

# Executar build e push
./docker/build-and-push.sh

# OU fazer manualmente:
docker build -f docker/Dockerfile -t seuusuario/unifiappay-api:1.0.0 .
docker login
docker push seuusuario/unifiappay-api:1.0.0
```

### 4️⃣ Deploy no Kubernetes

```bash
# Iniciar Minikube (se ainda não estiver rodando)
minikube start --cpus=4 --memory=8192

# Dar permissão ao script
chmod +x k8s/deploy.sh

# Executar deployment
./k8s/deploy.sh

# OU aplicar manualmente os manifests:
kubectl apply -f k8s/
```

### 5️⃣ Verificar Deployment

```bash
# Ver todos os recursos
kubectl get all -n unifiappay

# Ver pods
kubectl get pods -n unifiappay

# Ver services
kubectl get svc -n unifiappay

# Ver logs da API
kubectl logs -f deployment/unifiappay-api -n unifiappay

# Ver logs do PostgreSQL
kubectl logs -f deployment/postgres -n unifiappay
```

### 6️⃣ Acessar a API

```bash
# Com Minikube
minikube service unifiappay-api-service -n unifiappay

# OU via port-forward
kubectl port-forward -n unifiappay svc/unifiappay-api-service 8080:80

# Testar
curl http://localhost:8080/health
```

---

## 🔧 Funcionalidades da API

### Endpoints Disponíveis

#### 1. Health Check
```bash
GET /health

# Resposta:
{
  "status": "healthy",
  "service": "UniFIAP Pay API",
  "database": "healthy",
  "timestamp": "2024-11-02T10:30:00"
}
```

#### 2. Criar Pagamento PIX
```bash
POST /api/v1/pix/payment
Content-Type: application/json

{
  "pix_key": "teste@unifiappay.com.br",
  "amount": 150.00,
  "description": "Pagamento de serviço"
}

# Resposta (201):
{
  "transaction_id": "550e8400-e29b-41d4-a716-446655440000",
  "pix_key": "teste@unifiappay.com.br",
  "amount": 150.00,
  "description": "Pagamento de serviço",
  "status": "PENDING",
  "created_at": "2024-11-02T10:30:00"
}
```

#### 3. Consultar Pagamento
```bash
GET /api/v1/pix/payment/{transaction_id}

# Resposta (200):
{
  "id": "550e8400-e29b-41d4-a716-446655440000",
  "pix_key": "teste@unifiappay.com.br",
  "amount": 150.00,
  "status": "PENDING",
  "created_at": "2024-11-02T10:30:00",
  "updated_at": "2024-11-02T10:30:00"
}
```

#### 4. Listar Transações
```bash
GET /api/v1/pix/transactions

# Resposta (200):
{
  "transactions": [...],
  "count": 10
}
```

#### 5. Logs de Auditoria
```bash
GET /api/v1/audit

# Resposta (200):
{
  "audit_logs": [...],
  "count": 25
}
```

### 🧪 Suite de Testes Automatizada

```bash
# Dar permissão ao script
chmod +x test-api.sh

# Executar testes
./test-api.sh

# OU definir URL customizada
API_URL=http://192.168.49.2:30080 ./test-api.sh
```

---

## 🐳 Docker - Detalhes de Implementação

### Multi-Stage Build

O Dockerfile implementa **multi-stage build** para otimização:

1. **Stage 1 (Builder)**: Instala dependências em um virtual environment
2. **Stage 2 (Runtime)**: Copia apenas o necessário, reduzindo o tamanho final

### Práticas de Segurança Docker

✅ **Usuário não-root**: Aplicação roda como `appuser (UID 1001)`  
✅ **Imagem base mínima**: `python:3.11-slim`  
✅ **Atualização de pacotes**: `apt-get upgrade` no build  
✅ **Sem cache de pacotes**: `--no-cache-dir` no pip  
✅ **Health check**: Verificação automática de saúde  
✅ **Read-only filesystem**: Onde possível  
✅ **Volumes para logs**: Persistência de dados importantes  

### Rede Customizada (Docker Compose)

```yaml
networks:
  unifiappay-network:
    driver: bridge
    ipam:
      config:
        - subnet: 172.20.0.0/16
```

- **PostgreSQL**: `172.20.0.10`
- **API**: `172.20.0.20`
- Comunicação isolada e segura entre containers

### Volumes Persistentes

- `postgres-data`: Dados do banco PostgreSQL
- `app-logs`: Logs da aplicação

---

## ☸️ Kubernetes - Detalhes de Implementação

### Namespace Dedicado

```bash
kubectl create namespace unifiappay
```

Todos os recursos são isolados no namespace `unifiappay`.

### ConfigMaps

- **unifiappay-config**: Configurações da aplicação (DB_HOST, PORT, etc)
- **audit-scripts**: Scripts de auditoria e monitoramento

### Secrets

- **db-credentials**: Credenciais do PostgreSQL
- **api-secrets**: API Keys e tokens JWT

> ⚠️ **Produção**: Use ferramentas como **Sealed Secrets** ou **External Secrets Operator**

### Persistent Volumes

#### PostgreSQL (5Gi)
```yaml
- PersistentVolume: postgres-pv
- PersistentVolumeClaim: postgres-pvc
- StorageClass: manual
- AccessMode: ReadWriteOnce
```

#### Logs da API (2Gi)
```yaml
- PersistentVolume: app-logs-pv
- PersistentVolumeClaim: app-logs-pvc
- StorageClass: manual
- AccessMode: ReadWriteMany
```

### Deployments

#### PostgreSQL
- **Replicas**: 1 (StatefulSet seria ideal para produção)
- **Strategy**: Recreate
- **Resources**: CPU 250m-1000m, Memory 512Mi-1Gi
- **Probes**: Liveness e Readiness com `pg_isready`

#### API UniFIAP Pay
- **Replicas**: 3 (alta disponibilidade)
- **Strategy**: RollingUpdate (maxSurge: 1, maxUnavailable: 1)
- **Resources**: CPU 250m-1000m, Memory 256Mi-512Mi
- **Init Container**: Aguarda PostgreSQL estar disponível
- **Probes**: Liveness, Readiness e Startup em `/health`

### Services

1. **postgres-service** (ClusterIP): Acesso interno ao banco
2. **unifiappay-api-service** (NodePort:30080): Acesso externo à API
3. **unifiappay-api-headless** (ClusterIP None): Service discovery

### Security Context

#### Pod Level
```yaml
securityContext:
  runAsNonRoot: true
  runAsUser: 1001
  fsGroup: 1001
  seccompProfile:
    type: RuntimeDefault
```

#### Container Level
```yaml
securityContext:
  allowPrivilegeEscalation: false
  capabilities:
    drop:
      - ALL
  readOnlyRootFilesystem: true
```

### RBAC (Role-Based Access Control)

#### ServiceAccounts
- **unifiappay-sa**: Conta para a aplicação
- **audit-job-sa**: Conta para jobs de auditoria

#### Roles
- **unifiappay-role**: Permissões para pods, services, configmaps
- **audit-job-role**: Somente leitura para auditoria

### Jobs e CronJobs

#### Job de Auditoria Manual
```bash
kubectl create job --from=cronjob/audit-daily-cronjob manual-audit-1 -n unifiappay
```

#### CronJob de Auditoria Diária
- **Schedule**: `0 2 * * *` (2h da manhã)
- **ConcurrencyPolicy**: Forbid
- **History**: 5 sucessos, 3 falhas

### DaemonSet de Monitoramento

Executa em **todos os nós** do cluster:
- Coleta métricas de CPU/memória
- Monitora health dos nós
- Logs contínuos de status

```bash
# Ver logs do DaemonSet
kubectl logs -l app=monitoring-daemon -n unifiappay --tail=50
```

### Recursos Adicionais

#### HorizontalPodAutoscaler (HPA)
```yaml
minReplicas: 3
maxReplicas: 10
targetCPUUtilizationPercentage: 70
targetMemoryUtilizationPercentage: 80
```

#### NetworkPolicy
- Ingress: Permite tráfego na porta 5000
- Egress: PostgreSQL (5432), DNS (53), HTTPS (443)

#### PodDisruptionBudget
```yaml
minAvailable: 2  # Garante mínimo de 2 pods sempre
```

---

## 🔒 Práticas de Segurança Implementadas

### ✅ Nível de Container (Docker)

| Prática | Implementação | Arquivo |
|---------|---------------|---------|
| Multi-stage build | ✅ Builder + Runtime | `docker/Dockerfile` |
| Usuário não-root | ✅ appuser (UID 1001) | `docker/Dockerfile` |
| Imagem mínima | ✅ python:3.11-slim | `docker/Dockerfile` |
| Atualização de pacotes | ✅ apt-get upgrade | `docker/Dockerfile` |
| Health checks | ✅ HTTP /health | `docker/Dockerfile` |
| Scan de segurança | ✅ docker scan | `docker/build-and-push.sh` |

### ✅ Nível de Kubernetes

| Prática | Implementação | Arquivo |
|---------|---------------|---------|
| Security Contexts | ✅ runAsNonRoot, drop ALL capabilities | `k8s/05-deployment-api.yaml` |
| RBAC | ✅ ServiceAccounts + Roles | `k8s/07-rbac.yaml` |
| Secrets Management | ✅ Kubernetes Secrets | `k8s/02-secrets.yaml` |
| Network Policies | ✅ Ingress/Egress rules | `k8s/10-additional-resources.yaml` |
| Resource Limits | ✅ CPU/Memory limits | Todos os deployments |
| PodDisruptionBudget | ✅ minAvailable: 2 | `k8s/10-additional-resources.yaml` |
| ReadOnlyRootFilesystem | ✅ Onde aplicável | Containers |

### ✅ Nível de Aplicação

| Prática | Implementação |
|---------|---------------|
| Validação de input | ✅ Validação de pix_key e amount |
| Auditoria | ✅ Logs de todas as transações |
| Variáveis de ambiente | ✅ Secrets via env vars |
| Logging estruturado | ✅ Python logging |
| Compliance BACEN | ✅ Estrutura de auditoria |

---

## 📊 Comandos Úteis

### Docker

```bash
# Build local
docker build -f docker/Dockerfile -t unifiappay-api:local .

# Rodar localmente
docker run -p 5000:5000 unifiappay-api:local

# Ver logs
docker logs -f <container_id>

# Inspecionar imagem
docker inspect unifiappay-api:local

# Ver tamanho da imagem
docker images | grep unifiappay
```

### Docker Compose

```bash
# Subir ambiente
docker-compose up -d

# Ver logs
docker-compose logs -f api

# Parar ambiente
docker-compose down

# Rebuild
docker-compose up -d --build
```

### Kubernetes - Diagnóstico

```bash
# Status geral
kubectl get all -n unifiappay

# Descrever pod
kubectl describe pod <pod-name> -n unifiappay

# Logs
kubectl logs -f <pod-name> -n unifiappay

# Logs de container específico
kubectl logs -f <pod-name> -c api -n unifiappay

# Executar comando no pod
kubectl exec -it <pod-name> -n unifiappay -- /bin/sh

# Ver eventos
kubectl get events -n unifiappay --sort-by='.lastTimestamp'

# Ver uso de recursos
kubectl top pods -n unifiappay
kubectl top nodes
```

### Kubernetes - Gerenciamento

```bash
# Escalar deployment
kubectl scale deployment unifiappay-api --replicas=5 -n unifiappay

# Atualizar imagem
kubectl set image deployment/unifiappay-api api=seuusuario/unifiappay-api:2.0.0 -n unifiappay

# Rollback
kubectl rollout undo deployment/unifiappay-api -n unifiappay

# Ver histórico de rollouts
kubectl rollout history deployment/unifiappay-api -n unifiappay

# Restart deployment
kubectl rollout restart deployment/unifiappay-api -n unifiappay
```

### Kubernetes - Jobs e CronJobs

```bash
# Listar CronJobs
kubectl get cronjobs -n unifiappay

# Ver jobs executados
kubectl get jobs -n unifiappay

# Criar job manual a partir do CronJob
kubectl create job --from=cronjob/audit-daily-cronjob manual-audit -n unifiappay

# Ver logs do job
kubectl logs job/audit-compliance-job -n unifiappay

# Deletar job
kubectl delete job audit-compliance-job -n unifiappay
```

### Kubernetes - Monitoramento

```bash
# Logs do DaemonSet
kubectl logs -l app=monitoring-daemon -n unifiappay --tail=100

# Logs de todos os pods da API
kubectl logs -l app=unifiappay-api -n unifiappay --tail=50

# Watch nos pods
kubectl get pods -n unifiappay -w

# Describe HPA
kubectl describe hpa unifiappay-api-hpa -n unifiappay
```

---

## 📸 Evidências e Prints

### 1. Docker Build Sucesso

```bash
# Executar build
./docker/build-and-push.sh

# Saída esperada:
✅ Build completed successfully!
✅ Push completed successfully!
🎉 Image published:
  - seuusuario/unifiappay-api:1.0.0
  - seuusuario/unifiappay-api:latest
```

**Print**: Capture a saída do comando mostrando sucesso do build e push.

### 2. Docker Compose Rodando

```bash
docker-compose ps

# Saída esperada:
NAME                  STATUS    PORTS
unifiappay-api        Up        0.0.0.0:5000->5000/tcp
unifiappay-db         Up        0.0.0.0:5432->5432/tcp
```

**Print**: Capture `docker-compose ps` mostrando containers rodando.

### 3. Kubernetes Pods Rodando

```bash
kubectl get pods -n unifiappay

# Saída esperada:
NAME                              READY   STATUS    RESTARTS   AGE
postgres-xxx                      1/1     Running   0          5m
unifiappay-api-xxx                1/1     Running   0          5m
unifiappay-api-yyy                1/1     Running   0          5m
unifiappay-api-zzz                1/1     Running   0          5m
monitoring-daemon-xxx             1/1     Running   0          5m
```

**Print**: Capture todos os pods em estado Running.

### 4. Services Expostos

```bash
kubectl get svc -n unifiappay

# Saída esperada:
NAME                        TYPE        CLUSTER-IP       EXTERNAL-IP   PORT(S)          AGE
postgres-service            ClusterIP   10.96.xxx.xxx    <none>        5432/TCP         5m
unifiappay-api-service      NodePort    10.96.xxx.xxx    <none>        80:30080/TCP     5m
unifiappay-api-headless     ClusterIP   None             <none>        5000/TCP         5m
```

**Print**: Capture services criados.

### 5. PersistentVolumes

```bash
kubectl get pv,pvc -n unifiappay

# Saída esperada:
NAME                          CAPACITY   ACCESS MODES   STATUS   CLAIM
persistentvolume/postgres-pv  5Gi        RWO            Bound    unifiappay/postgres-pvc
persistentvolume/app-logs-pv  2Gi        RWX            Bound    unifiappay/app-logs-pvc
```

**Print**: Capture PVs e PVCs em estado Bound.

### 6. Health Check da API

```bash
curl http://<MINIKUBE_IP>:30080/health | jq

# Saída esperada:
{
  "status": "healthy",
  "service": "UniFIAP Pay API",
  "database": "healthy",
  "timestamp": "2024-11-02T10:30:00"
}
```

**Print**: Capture resposta do health check.

### 7. Criar Pagamento PIX

```bash
curl -X POST http://<MINIKUBE_IP>:30080/api/v1/pix/payment \
  -H "Content-Type: application/json" \
  -d '{
    "pix_key": "teste@unifiappay.com.br",
    "amount": 150.00,
    "description": "Pagamento teste"
  }' | jq

# Saída esperada (201):
{
  "transaction_id": "550e8400-...",
  "pix_key": "teste@unifiappay.com.br",
  "amount": 150.0,
  "status": "PENDING",
  ...
}
```

**Print**: Capture criação de transação.

### 8. Logs da Aplicação

```bash
kubectl logs deployment/unifiappay-api -n unifiappay --tail=20

# Saída esperada:
INFO - Transação PIX criada: 550e8400-...
INFO - Auditoria registrada: CREATE
```

**Print**: Capture logs mostrando transações processadas.

### 9. Job de Auditoria

```bash
kubectl logs job/audit-compliance-job -n unifiappay

# Saída esperada:
=== UniFIAP Pay - Audit Job ===
✓ No suspicious patterns detected
✓ Data integrity verified
✓ Compliance report generated
Audit completed successfully
```

**Print**: Capture execução do job de auditoria.

### 10. DaemonSet Monitoramento

```bash
kubectl logs -l app=monitoring-daemon -n unifiappay --tail=10

# Saída esperada:
=== UniFIAP Pay - Monitoring DaemonSet ===
Node: minikube
Monitoring active on node minikube
```

**Print**: Capture logs do DaemonSet.

### 11. HPA (Horizontal Pod Autoscaler)

```bash
kubectl get hpa -n unifiappay

# Saída esperada:
NAME                  REFERENCE                   TARGETS   MINPODS   MAXPODS   REPLICAS
unifiappay-api-hpa    Deployment/unifiappay-api   45%/70%   3         10        3
```

**Print**: Capture HPA configurado.

### 12. RBAC

```bash
kubectl get sa,roles,rolebindings -n unifiappay

# Saída esperada:
serviceaccount/unifiappay-sa
serviceaccount/audit-job-sa
role.rbac/unifiappay-role
role.rbac/audit-job-role
rolebinding.rbac/unifiappay-rolebinding
rolebinding.rbac/audit-job-rolebinding
```

**Print**: Capture recursos RBAC criados.

---

## 🚨 Troubleshooting

### Problema: Pod em CrashLoopBackOff

```bash
# Ver logs
kubectl logs <pod-name> -n unifiappay

# Ver eventos
kubectl describe pod <pod-name> -n unifiappay

# Causas comuns:
# - Banco de dados não acessível
# - Secrets não configuradas
# - Imagem não encontrada
```

### Problema: Imagem não encontrada (ImagePullBackOff)

```bash
# Verificar se a imagem existe no Docker Hub
docker pull seuusuario/unifiappay-api:1.0.0

# Atualizar deployment com imagem correta
kubectl set image deployment/unifiappay-api api=seuusuario/unifiappay-api:1.0.0 -n unifiappay
```

### Problema: PersistentVolumeClaim em Pending

```bash
# Verificar PV e PVC
kubectl get pv,pvc -n unifiappay

# No Minikube, pode ser necessário:
minikube ssh
sudo mkdir -p /mnt/data/postgres /mnt/data/app-logs
sudo chmod 777 /mnt/data/postgres /mnt/data/app-logs
exit
```

### Problema: Service não acessível

```bash
# Com Minikube, use:
minikube service unifiappay-api-service -n unifiappay

# OU port-forward:
kubectl port-forward -n unifiappay svc/unifiappay-api-service 8080:80
```

### Problema: Banco de dados connection refused

```bash
# Verificar se PostgreSQL está rodando
kubectl get pods -n unifiappay -l app=postgres

# Ver logs do PostgreSQL
kubectl logs deployment/postgres -n unifiappay

# Testar conexão de dentro do pod da API
kubectl exec -it deployment/unifiappay-api -n unifiappay -- \
  nc -zv postgres-service 5432
```

---

## 📚 Conceitos Avaliados

### ✅ 1. Docker e Imagem (2,0 pts)

- [x] Dockerfile funcional com multi-stage build
- [x] Atualização de pacotes e dependências
- [x] Configuração de volumes persistentes
- [x] Publicação no Docker Hub
- [x] Práticas de segurança (non-root user, minimal image)

### ✅ 2. Rede e Segurança Docker (1,5 pts)

- [x] Rede customizada (unifiappay-network)
- [x] Containers API + DB na mesma rede
- [x] Variáveis de ambiente seguras
- [x] Comunicação segura entre API e banco PIX

### ✅ 3. Kubernetes - Estrutura do Cluster (3,0 pts)

- [x] Namespace `unifiappay` criado
- [x] Deployments (PostgreSQL e API)
- [x] Services (ClusterIP, NodePort, Headless)
- [x] PersistentVolumes e PersistentVolumeClaims
- [x] ConfigMaps e Secrets
- [x] Job e CronJob para auditoria
- [x] Organização de YAMLs em `/k8s`

### ✅ 4. Kubernetes - Segurança e Operação (2,0 pts)

- [x] Limites de CPU e memória em todos os workloads
- [x] Security Contexts (Pod e Container level)
- [x] DaemonSet de monitoramento
- [x] Evidências com `kubectl get pods`, logs e prints

### ✅ 5. Documentação e Evidências (1,5 pts)

- [x] README completo explicando todos os passos
- [x] Scripts automatizados (build, deploy, test, cleanup)
- [x] Prints e logs comprovando funcionamento
- [x] Estrutura de repositório organizada

---

## 🎁 Diferenciais Implementados

### ✅ RBAC / ServiceAccount
- ServiceAccounts dedicadas para API e Jobs
- Roles com least privilege principle
- RoleBindings configurados

### ✅ Manifests Organizados
- Arquivos numerados para ordem de aplicação
- Separação por tipo de recurso
- Scripts de automação

### ✅ Monitoramento
- DaemonSet rodando em todos os nós
- Health checks em todos os componentes
- Logs estruturados

### ✅ Alta Disponibilidade
- HPA configurado (3-10 replicas)
- PodDisruptionBudget (mínimo 2 pods)
- RollingUpdate strategy
- Readiness/Liveness probes

### ✅ Network Security
- NetworkPolicy com regras de Ingress/Egress
- Comunicação isolada entre componentes

### 🔄 Sugestões para Implementação Futura

- [ ] **Helm Charts**: Empacotamento com Helm
- [ ] **Kustomize**: Gerenciamento de ambientes
- [ ] **CI/CD Pipeline**: GitHub Actions / GitLab CI
- [ ] **Prometheus + Grafana**: Dashboards de monitoramento
- [ ] **Loki**: Agregação de logs
- [ ] **Istio**: Service Mesh
- [ ] **Cert-Manager**: Certificados TLS automáticos
- [ ] **External Secrets Operator**: Integração com Vault

---

## 📝 Notas de Produção

### ⚠️ Antes de ir para produção:

1. **Secrets Management**
   - Migrar para Vault, AWS Secrets Manager ou Sealed Secrets
   - Nunca commitar secrets no Git

2. **Database**
   - Usar StatefulSet ao invés de Deployment
   - Configurar backup automatizado
   - Considerar serviço gerenciado (RDS, Cloud SQL)

3. **Observabilidade**
   - Implementar Prometheus + Grafana
   - Configurar alertas
   - APM (Application Performance Monitoring)

4. **Segurança**
   - Scan de vulnerabilidades contínuo
   - Implementar WAF
   - Penetration testing
   - Compliance audit

5. **Alta Disponibilidade**
   - Multi-region deployment
   - Disaster Recovery plan
   - Backup e restore procedures

6. **Performance**
   - Load testing
   - Tuning de database
   - CDN para assets estáticos

---

## 👨‍💻 Autor

**Nome**: Roberta  
**Projeto**: CP3 - UniFIAP Pay  
**Instituição**: FIAP  
**Data**: Novembro 2024  

---

## 📄 Licença

Este projeto é parte de um trabalho acadêmico da FIAP.

---

## 🤝 Contribuindo

Este é um projeto acadêmico, mas sugestões são bem-vindas!

1. Fork o projeto
2. Crie uma branch para sua feature (`git checkout -b feature/AmazingFeature`)
3. Commit suas mudanças (`git commit -m 'Add some AmazingFeature'`)
4. Push para a branch (`git push origin feature/AmazingFeature`)
5. Abra um Pull Request

---

## 📞 Suporte

Para dúvidas e suporte:
- Abra uma [Issue](https://github.com/seuusuario/cp3/issues)
- Entre em contato via email

---





## ✅ Checklist de Entrega

- [x] Código da aplicação (`/src`)
- [x] Dockerfile otimizado (`/docker`)
- [x] Docker Compose (`/docker`)
- [x] YAMLs Kubernetes (`/k8s`)
- [x] Scripts de automação
- [x] README completo
- [x] Documentação de evidências
- [x] .gitignore configurado
- [x] Estrutura de diretórios organizada

---

**🏦 UniFIAP Pay - Pagamentos PIX seguros e escaláveis! 🚀**

---

# 📸 Screenshots e Evidências

![Docker Compose PS](./img/01-docker-compose-ps.png)

![Health Check](./img/02-docker-health-check.png)

![Create Payment](./img/03-api-create-payment.png)

![List Transactions](./img/04-api-list-transactions.png)

![Kubectl Get All](./img/05-kubectl-get-all.png)

![Kubectl Get Pods](./img/06-kubectl-get-pods.png)

![RBAC](./img/07-kubectl-rbac.png)

![HPA PDB](./img/08-kubectl-hpa-pdb.png)

![Deployment Details](./img/09-kubectl-describe-deployment.png)

![Docker Images](./img/10-docker-images.png)

![Docker Push](./img/11-docker-push-dockerhub.png)

![Docker Hub Repo](./img/12-dockerhub-repository.png)

![K8s API Test](./img/13-kubernetes-api-test.png)

![Project Structure](./img/14-project-structure.png)

---
