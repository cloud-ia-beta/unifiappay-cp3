#!/bin/bash

# Script de implantação no Kubernetes
# UniFIAP Pay - API de Pagamentos PIX

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== UniFIAP Pay - Kubernetes Deployment ===${NC}\n"

# Verificar se kubectl está instalado
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}❌ kubectl não encontrado. Instale o kubectl primeiro.${NC}"
    exit 1
fi

# Verificar se o cluster está acessível
echo -e "${YELLOW}🔍 Verificando conexão com o cluster...${NC}"
if ! kubectl cluster-info &> /dev/null; then
    echo -e "${RED}❌ Não foi possível conectar ao cluster Kubernetes.${NC}"
    echo -e "${YELLOW}💡 Certifique-se que o Minikube/Kind está rodando.${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Cluster acessível!${NC}\n"

# Aplicar manifests na ordem correta
echo -e "${YELLOW}📦 Aplicando manifests do Kubernetes...${NC}\n"

# 1. Namespace
echo -e "${BLUE}→ Criando namespace...${NC}"
kubectl apply -f k8s/00-namespace.yaml

# 2. ConfigMaps e Secrets
echo -e "${BLUE}→ Criando ConfigMaps...${NC}"
kubectl apply -f k8s/01-configmap.yaml

echo -e "${BLUE}→ Criando Secrets...${NC}"
kubectl apply -f k8s/02-secrets.yaml

# 3. RBAC
echo -e "${BLUE}→ Configurando RBAC...${NC}"
kubectl apply -f k8s/07-rbac.yaml

# 4. Persistent Volumes
echo -e "${BLUE}→ Criando Persistent Volumes...${NC}"
kubectl apply -f k8s/03-persistentvolumes.yaml

# 5. Database Deployment
echo -e "${BLUE}→ Deploying PostgreSQL...${NC}"
kubectl apply -f k8s/04-deployment-postgres.yaml

# 6. Services
echo -e "${BLUE}→ Criando Services...${NC}"
kubectl apply -f k8s/06-services.yaml

# Aguardar PostgreSQL estar pronto
echo -e "${YELLOW}⏳ Aguardando PostgreSQL estar pronto...${NC}"
kubectl wait --for=condition=ready pod -l app=postgres -n unifiappay --timeout=120s

# 7. API Deployment
echo -e "${BLUE}→ Deploying API...${NC}"
kubectl apply -f k8s/05-deployment-api.yaml

# 8. Jobs e CronJobs
echo -e "${BLUE}→ Criando Jobs e CronJobs...${NC}"
kubectl apply -f k8s/08-jobs-cronjobs.yaml

# 9. DaemonSet
echo -e "${BLUE}→ Criando DaemonSet de monitoramento...${NC}"
kubectl apply -f k8s/09-daemonset.yaml

# 10. Recursos adicionais (HPA, NetworkPolicy, PDB)
echo -e "${BLUE}→ Aplicando recursos adicionais...${NC}"
kubectl apply -f k8s/10-additional-resources.yaml

echo -e "\n${GREEN}✅ Todos os manifests aplicados!${NC}\n"

# Aguardar pods estarem prontos
echo -e "${YELLOW}⏳ Aguardando pods da API estarem prontos...${NC}"
kubectl wait --for=condition=ready pod -l app=unifiappay-api -n unifiappay --timeout=180s

echo -e "\n${GREEN}🎉 Deployment concluído com sucesso!${NC}\n"

# Mostrar status
echo -e "${YELLOW}📊 Status do deployment:${NC}\n"

echo -e "${BLUE}Pods:${NC}"
kubectl get pods -n unifiappay

echo -e "\n${BLUE}Services:${NC}"
kubectl get svc -n unifiappay

echo -e "\n${BLUE}PersistentVolumeClaims:${NC}"
kubectl get pvc -n unifiappay

echo -e "\n${BLUE}Jobs:${NC}"
kubectl get jobs -n unifiappay

echo -e "\n${BLUE}CronJobs:${NC}"
kubectl get cronjobs -n unifiappay

echo -e "\n${BLUE}DaemonSets:${NC}"
kubectl get daemonsets -n unifiappay

# Informações de acesso
echo -e "\n${GREEN}📍 Informações de Acesso:${NC}"

if command -v minikube &> /dev/null && minikube status &> /dev/null; then
    MINIKUBE_IP=$(minikube ip)
    echo -e "  API URL: http://${MINIKUBE_IP}:30080"
    echo -e "  Health Check: http://${MINIKUBE_IP}:30080/health"
    echo -e "\n${YELLOW}💡 Dica: Use 'minikube service unifiappay-api-service -n unifiappay' para abrir automaticamente${NC}"
elif command -v kubectl &> /dev/null; then
    echo -e "  Execute: kubectl port-forward -n unifiappay svc/unifiappay-api-service 8080:80"
    echo -e "  Depois acesse: http://localhost:8080/health"
fi

echo -e "\n${GREEN}✨ Deployment finalizado!${NC}"
