# ============================================
# FortressX IDPS — Dockerfile
# Multi-stage build: React frontend + Python backend
# ============================================

# ---- Stage 1: Build React Frontend ----
FROM node:20-alpine AS frontend-builder

WORKDIR /app/web

# Copy package files and install dependencies
COPY web/package.json web/package-lock.json* ./
RUN npm ci --no-audit --no-fund

# Copy frontend source and build
COPY web/ ./
RUN npm run build

# ---- Stage 2: Python Backend + Compiled Frontend ----
FROM python:3.12-slim

# Labels
LABEL maintainer="FortressX Security"
LABEL description="FortressX IDPS — Intrusion Detection & Prevention System"
LABEL version="3.0.0"

# Environment
ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    FORTRESSX_DOCKER=1

# Install system dependencies for packet capture
RUN apt-get update && apt-get install -y --no-install-recommends \
    libpcap-dev \
    tcpdump \
    iptables \
    net-tools \
    iproute2 \
    libcap2-bin \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user (will run as root for packet capture, but app code is owned by this user)
RUN groupadd -r fortressx && useradd -r -g fortressx -d /app -s /bin/bash fortressx

WORKDIR /app

# Install Python dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy backend source code
COPY api/ ./api/
COPY core/ ./core/
COPY database/ ./database/
COPY scripts/ ./scripts/
COPY main.py .
COPY config.json .
COPY .env.example .

# Copy compiled React frontend from builder stage
COPY --from=frontend-builder /app/web/dist ./web/dist/

# Create data directories
RUN mkdir -p /app/data/models /app/data/reports /app/data/audit /app/logs /app/certs \
    && chown -R fortressx:fortressx /app

# Copy ML models if they exist (shell cp handles missing source gracefully)
COPY data/ ./data/ 

# Generate .env from example if not mounted
RUN cp .env.example .env.docker

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 \
    CMD curl -f http://localhost:8080/health || exit 1

# Expose ports
# 8080 = API + Dashboard
# 8443 = HTTPS (if SSL configured)
EXPOSE 8080 8443

# Startup script
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["python", "-m", "api.server"]
