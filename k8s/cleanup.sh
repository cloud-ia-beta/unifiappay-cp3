#!/bin/bash

# Script de limpeza/remoção do deployment
# UniFIAP Pay - API de Pagamentos PIX

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}=== UniFIAP Pay - Cleanup ===${NC}\n"

read -p "Tem certeza que deseja remover todos os recursos do UniFIAP Pay? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${GREEN}Operação cancelada.${NC}"
    exit 0
fi

echo -e "\n${YELLOW}🧹 Removendo recursos do Kubernetes...${NC}\n"

# Deletar na ordem inversa
kubectl delete -f k8s/10-additional-resources.yaml --ignore-not-found=true
kubectl delete -f k8s/09-daemonset.yaml --ignore-not-found=true
kubectl delete -f k8s/08-jobs-cronjobs.yaml --ignore-not-found=true
kubectl delete -f k8s/05-deployment-api.yaml --ignore-not-found=true
kubectl delete -f k8s/06-services.yaml --ignore-not-found=true
kubectl delete -f k8s/04-deployment-postgres.yaml --ignore-not-found=true
kubectl delete -f k8s/03-persistentvolumes.yaml --ignore-not-found=true
kubectl delete -f k8s/07-rbac.yaml --ignore-not-found=true
kubectl delete -f k8s/02-secrets.yaml --ignore-not-found=true
kubectl delete -f k8s/01-configmap.yaml --ignore-not-found=true

echo -e "\n${YELLOW}⏳ Aguardando recursos serem removidos...${NC}"
sleep 5

# Deletar namespace (isso remove tudo que sobrou)
kubectl delete namespace unifiappay --ignore-not-found=true

echo -e "\n${GREEN}✅ Cleanup concluído!${NC}"
