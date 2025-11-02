#!/bin/bash

# Script de build e publicação da imagem Docker
# UniFIAP Pay - API de Pagamentos PIX

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== UniFIAP Pay - Docker Build & Push ===${NC}\n"

# Configurações
DOCKER_USERNAME="${DOCKER_USERNAME:-seuusuario}"
IMAGE_NAME="unifiappay-api"
IMAGE_TAG="${IMAGE_TAG:-1.0.0}"
FULL_IMAGE_NAME="${DOCKER_USERNAME}/${IMAGE_NAME}:${IMAGE_TAG}"
FULL_IMAGE_LATEST="${DOCKER_USERNAME}/${IMAGE_NAME}:latest"

echo -e "${YELLOW}📋 Configurações:${NC}"
echo "  Docker Username: $DOCKER_USERNAME"
echo "  Image Name: $IMAGE_NAME"
echo "  Image Tag: $IMAGE_TAG"
echo "  Full Image: $FULL_IMAGE_NAME"
echo ""

# Build da imagem
echo -e "${YELLOW}🔨 Building Docker image...${NC}"
docker build \
  -f docker/Dockerfile \
  -t ${FULL_IMAGE_NAME} \
  -t ${FULL_IMAGE_LATEST} \
  --build-arg BUILD_DATE=$(date -u +'%Y-%m-%dT%H:%M:%SZ') \
  --build-arg VCS_REF=$(git rev-parse --short HEAD 2>/dev/null || echo "unknown") \
  .

if [ $? -eq 0 ]; then
  echo -e "${GREEN}✅ Build completed successfully!${NC}\n"
else
  echo -e "${RED}❌ Build failed!${NC}"
  exit 1
fi

# Verificar imagem
echo -e "${YELLOW}🔍 Image details:${NC}"
docker images | grep ${IMAGE_NAME}
echo ""

# Scan de segurança (se disponível)
if command -v docker scan &> /dev/null; then
  echo -e "${YELLOW}🔒 Running security scan...${NC}"
  docker scan ${FULL_IMAGE_NAME} || echo -e "${YELLOW}⚠️  Security scan not available or found vulnerabilities${NC}"
  echo ""
fi

# Login no Docker Hub
echo -e "${YELLOW}🔐 Logging in to Docker Hub...${NC}"
if [ -z "$DOCKER_PASSWORD" ]; then
  docker login -u ${DOCKER_USERNAME}
else
  echo "$DOCKER_PASSWORD" | docker login -u ${DOCKER_USERNAME} --password-stdin
fi

if [ $? -ne 0 ]; then
  echo -e "${RED}❌ Docker login failed!${NC}"
  exit 1
fi

# Push da imagem
echo -e "${YELLOW}⬆️  Pushing image to Docker Hub...${NC}"
docker push ${FULL_IMAGE_NAME}
docker push ${FULL_IMAGE_LATEST}

if [ $? -eq 0 ]; then
  echo -e "${GREEN}✅ Push completed successfully!${NC}\n"
  echo -e "${GREEN}🎉 Image published:${NC}"
  echo "  - ${FULL_IMAGE_NAME}"
  echo "  - ${FULL_IMAGE_LATEST}"
else
  echo -e "${RED}❌ Push failed!${NC}"
  exit 1
fi

echo -e "\n${GREEN}✨ All done!${NC}"
