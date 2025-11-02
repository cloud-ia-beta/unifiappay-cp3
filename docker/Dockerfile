# Multi-stage build para otimização e segurança
# Stage 1: Build
FROM python:3.11-slim AS builder

# Metadados da imagem
LABEL maintainer="UniFIAP Pay Security Team"
LABEL description="API de Pagamentos PIX - UniFIAP Pay"
LABEL version="1.0.0"

# Criar diretório de trabalho
WORKDIR /app

# Copiar apenas requirements primeiro (cache layer)
COPY src/requirements.txt .

# Instalar dependências em um virtual environment
RUN python -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir --upgrade pip && \
    /opt/venv/bin/pip install --no-cache-dir -r requirements.txt

# Stage 2: Runtime
FROM python:3.11-slim

# Atualizar pacotes do sistema e instalar apenas o necessário
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
    ca-certificates \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Criar usuário não-root para segurança
RUN groupadd -r appuser && \
    useradd -r -g appuser -u 1001 -m -s /sbin/nologin appuser

# Definir diretório de trabalho
WORKDIR /app

# Copiar virtual environment do stage de build
COPY --from=builder /opt/venv /opt/venv

# Copiar código da aplicação
COPY --chown=appuser:appuser src/ .

# Criar diretório para logs com permissões corretas
RUN mkdir -p /app/logs && \
    chown -R appuser:appuser /app/logs

# Ativar virtual environment
ENV PATH="/opt/venv/bin:$PATH"

# Variáveis de ambiente padrão (podem ser sobrescritas)
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PORT=5000

# Expor porta da aplicação
EXPOSE 5000

# Trocar para usuário não-root
USER appuser

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
    CMD python -c "import requests; requests.get('http://localhost:5000/health', timeout=2)" || exit 1

# Volume para logs persistentes
VOLUME ["/app/logs"]

# Comando para iniciar a aplicação com Gunicorn (production-ready)
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "4", "--timeout", "60", "--access-logfile", "/app/logs/access.log", "--error-logfile", "/app/logs/error.log", "app:app"]
