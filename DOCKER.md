# FortressX IDPS — Docker Deployment Guide

> **One command to deploy a production-grade Intrusion Detection & Prevention System.**

---

## Quick Start (30 seconds)

```bash
# Clone the repository
git clone https://github.com/your-org/fortressx.git
cd fortressx

# Start FortressX
docker compose up -d

# Open dashboard
open http://localhost:8080
```

**Default login**: `admin` / `admin123`

That's it. FortressX is now monitoring your network.

---

## Table of Contents

1. [Prerequisites](#1-prerequisites)
2. [Installation Methods](#2-installation-methods)
3. [Configuration](#3-configuration)
4. [Network Modes](#4-network-modes)
5. [SSL/HTTPS Setup](#5-sslhttps-setup)
6. [Data Persistence](#6-data-persistence)
7. [Production Deployment](#7-production-deployment)
8. [Troubleshooting](#8-troubleshooting)
9. [Commands Reference](#9-commands-reference)
10. [Architecture](#10-architecture)

---

## 1. Prerequisites

| Requirement | Minimum | Recommended |
|-------------|---------|-------------|
| **Docker** | 20.10+ | 24.0+ |
| **Docker Compose** | v2.0+ | v2.20+ |
| **RAM** | 512 MB | 2 GB |
| **Disk** | 500 MB | 2 GB |
| **OS** | Linux, macOS, Windows | Linux (for host networking) |

### Install Docker

```bash
# Linux (Ubuntu/Debian)
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER

# macOS
brew install --cask docker

# Windows
# Download Docker Desktop from https://docker.com/products/docker-desktop
```

---

## 2. Installation Methods

### Method A: Docker Compose (Recommended)

```bash
# Clone repository
git clone https://github.com/your-org/fortressx.git
cd fortressx

# Start everything
docker compose up -d

# View logs
docker compose logs -f

# Stop
docker compose down
```

### Method B: Docker Run (Single Command)

```bash
docker build -t fortressx .

# Linux (full capabilities)
docker run -d \
  --name fortressx \
  --network host \
  --cap-add NET_RAW \
  --cap-add NET_ADMIN \
  -v fortressx-data:/app/data \
  -v fortressx-logs:/app/logs \
  -p 8080:8080 \
  fortressx

# macOS / Windows (no host networking)
docker run -d \
  --name fortressx \
  --cap-add NET_RAW \
  -p 8080:8080 \
  -v fortressx-data:/app/data \
  fortressx
```

### Method C: Pre-built Image (Docker Hub)

```bash
# Pull and run (when published)
docker pull fortressx/idps:latest
docker run -d --network host --cap-add NET_RAW --name fortressx fortressx/idps:latest
```

---

## 3. Configuration

### Environment Variables

Create a `.env` file or pass variables via `docker compose`:

```env
# ===== Authentication =====
ENABLE_AUTH=true
JWT_SECRET_KEY=                          # Auto-generated if empty
JWT_EXPIRE_MINUTES=1440                  # 24 hours
DEFAULT_ADMIN_PASSWORD=admin123          # CHANGE THIS!
DEFAULT_VIEWER_PASSWORD=viewer123        # CHANGE THIS!

# ===== Threat Intelligence (Optional) =====
ABUSEIPDB_API_KEY=your_key               # Free: 1000 lookups/day
VIRUSTOTAL_API_KEY=your_key              # Free: 500 lookups/day

# ===== AI Analysis (Optional) =====
OPENROUTER_API_KEY=your_key              # Free models available

# ===== SSL/TLS (Optional) =====
SSL_KEYFILE=/app/certs/fortressx.key
SSL_CERTFILE=/app/certs/fortressx.crt

# ===== Email Notifications (Optional) =====
IDS_SMTP_PASSWORD=your_gmail_app_password
```

### Using Custom .env File

```yaml
# In docker-compose.yml, uncomment:
volumes:
  - ./.env:/app/.env:ro
```

Or pass directly:

```bash
docker run -d --env-file .env --name fortressx fortressx
```

---

## 4. Network Modes

FortressX needs access to network traffic to detect intrusions. Docker networking affects what it can see.

### Linux: Host Network (Full Detection) ✅

```yaml
# docker-compose.yml
services:
  fortressx:
    network_mode: host
    cap_add:
      - NET_RAW       # Packet capture
      - NET_ADMIN      # IPS blocking
```

- ✅ Sees ALL host network traffic
- ✅ Can block attackers via iptables (IPS mode)
- ✅ Full IDPS capability
- ⚠️ Container shares host's network stack

### macOS / Windows: Bridge Network (Limited)

```yaml
# docker-compose.yml
services:
  fortressx:
    ports:
      - "8080:8080"
    cap_add:
      - NET_RAW
    # Remove network_mode: host
```

- ⚠️ Only sees traffic to/from the container
- ⚠️ Cannot block host-level IPs
- ✅ Dashboard and API work normally
- ✅ Good for demo/testing

### Docker Desktop + Port Mirroring (Advanced)

For macOS/Windows with full traffic visibility, mirror traffic to the container:

```bash
# On the host, mirror traffic to a tap interface
# Then attach that interface to the Docker container
docker run --network host --cap-add NET_RAW fortressx
```

---

## 5. SSL/HTTPS Setup

### Option A: Self-Signed Certificate (Development)

```bash
# Generate certificates inside the container
docker exec fortressx python scripts/generate_ssl.py

# Or generate on host and mount
mkdir -p certs
openssl req -x509 -newkey rsa:4096 \
  -keyout certs/fortressx.key \
  -out certs/fortressx.crt \
  -days 365 -nodes \
  -subj "/CN=FortressX IDPS"
```

Then mount the certs:

```yaml
# docker-compose.yml
volumes:
  - ./certs:/app/certs:ro
environment:
  - SSL_KEYFILE=/app/certs/fortressx.key
  - SSL_CERTFILE=/app/certs/fortressx.crt
```

### Option B: Let's Encrypt (Production)

Use a reverse proxy like Nginx or Traefik in front of FortressX:

```yaml
# docker-compose.yml with Traefik
services:
  traefik:
    image: traefik:v3
    command:
      - "--entrypoints.web.address=:80"
      - "--entrypoints.websecure.address=:443"
      - "--certificatesresolvers.letsencrypt.acme.email=admin@example.com"
      - "--certificatesresolvers.letsencrypt.acme.storage=/certs/acme.json"
      - "--certificatesresolvers.letsencrypt.acme.httpchallenge.entrypoint=web"
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./certs:/certs
      - /var/run/docker.sock:/var/run/docker.sock:ro

  fortressx:
    build: .
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.fortressx.rule=Host(`ids.example.com`)"
      - "traefik.http.routers.fortressx.entrypoints=websecure"
      - "traefik.http.routers.fortressx.tls.certresolver=letsencrypt"
```

---

## 6. Data Persistence

FortressX uses Docker named volumes to persist data across container restarts.

| Volume | Path in Container | Contains |
|--------|-------------------|----------|
| `fortressx-data` | `/app/data` | ML models, reports, audit logs |
| `fortressx-db` | `/app` | SQLite database (`ids.db`) |
| `fortressx-logs` | `/app/logs` | Application logs |

### Backup Data

```bash
# Backup database
docker cp fortressx:/app/ids.db ./backup/ids.db

# Backup all data
docker run --rm -v fortressx-data:/data -v $(pwd)/backup:/backup \
  alpine tar czf /backup/fortressx-data.tar.gz /data

# Backup volumes
docker compose down
docker volume inspect fortressx-data
```

### Restore Data

```bash
# Restore database
docker cp ./backup/ids.db fortressx:/app/ids.db
docker restart fortressx
```

---

## 7. Production Deployment

### Production docker-compose.yml

```yaml
services:
  fortressx:
    build: .
    container_name: fortressx-prod
    restart: always
    network_mode: host
    cap_add:
      - NET_RAW
      - NET_ADMIN

    environment:
      - ENABLE_AUTH=true
      - JWT_EXPIRE_MINUTES=480          # 8 hours for production
      - DEFAULT_ADMIN_PASSWORD=${ADMIN_PASSWORD}
      - ABUSEIPDB_API_KEY=${ABUSEIPDB_KEY}
      - VIRUSTOTAL_API_KEY=${VT_KEY}

    volumes:
      - ./.env:/app/.env:ro
      - ./certs:/app/certs:ro
      - fortressx-data:/app/data
      - fortressx-db:/app
      - fortressx-logs:/app/logs

    deploy:
      resources:
        limits:
          memory: 2G
          cpus: '2.0'
        reservations:
          memory: 512M
          cpus: '0.5'

    logging:
      driver: json-file
      options:
        max-size: "50m"
        max-file: "5"

volumes:
  fortressx-data:
  fortressx-db:
  fortressx-logs:
```

### Production Checklist

- [ ] Change default passwords in `.env`
- [ ] Generate a strong `JWT_SECRET_KEY`
- [ ] Enable SSL/HTTPS
- [ ] Set up log rotation
- [ ] Configure threat intel API keys
- [ ] Set up email notifications
- [ ] Test IPS mode works (`--cap-add NET_ADMIN`)
- [ ] Set resource limits
- [ ] Enable Docker restart policy
- [ ] Set up backup schedule

---

## 8. Troubleshooting

### Container won't start

```bash
# Check logs
docker compose logs fortressx

# Check container status
docker ps -a

# Enter container shell
docker exec -it fortressx bash
```

### "Permission denied" for packet capture

```bash
# Ensure NET_RAW capability
docker run --cap-add NET_RAW fortressx

# Or run privileged (not recommended for production)
docker run --privileged fortressx
```

### Dashboard not loading

```bash
# Check if the build exists
docker exec fortressx ls /app/web/dist/

# Check health endpoint
curl http://localhost:8080/health

# Check the API docs
open http://localhost:8080/docs
```

### Database locked errors

```bash
# Stop container, backup db, restart
docker compose stop
docker cp fortressx:/app/ids.db ./ids.db.backup
docker compose up -d
```

### Can't see network traffic (macOS/Windows)

Docker Desktop uses a VM, so `network_mode: host` doesn't expose the real host network.

**Solutions:**
1. Run FortressX directly on the host for full traffic visibility
2. Use a Linux VM with Docker
3. Use the container for API/dashboard only, and run the sniffer on the host

---

## 9. Commands Reference

```bash
# ===== Lifecycle =====
docker compose up -d              # Start in background
docker compose up --build         # Rebuild and start
docker compose down               # Stop and remove containers
docker compose restart             # Restart
docker compose stop                # Stop without removing

# ===== Monitoring =====
docker compose logs -f             # Follow logs
docker compose logs --tail=100     # Last 100 lines
docker compose ps                  # Container status

# ===== Debugging =====
docker exec -it fortressx-idps bash        # Shell access
docker exec fortressx-idps python -c "..."  # Run Python commands
docker stats fortressx-idps                 # Resource usage

# ===== Maintenance =====
docker cp fortressx-idps:/app/ids.db .      # Export database
docker compose pull                         # Update image
docker system prune -f                      # Clean unused data

# ===== API Quick Test =====
curl http://localhost:8080/health
curl http://localhost:8080/api/status
curl -X POST http://localhost:8080/api/login \
  -H "Content-Type: application/json" \
  -d '{"username":"admin","password":"admin123"}'
```

---

## 10. Architecture

```
┌─────────────────────────────────────────────────────────┐
│                  Docker Container                        │
│                                                          │
│  ┌──────────────┐    ┌──────────────────────────────┐   │
│  │  React Build  │    │       FastAPI Server          │   │
│  │  (Static)     │◄──►│                              │   │
│  │  /web/dist    │    │  ┌─────────┐ ┌───────────┐  │   │
│  └──────────────┘    │  │ Detector │ │ ML Engine │  │   │
│                       │  └────┬────┘ └─────┬─────┘  │   │
│  ┌──────────────┐    │       │             │        │   │
│  │   Scapy       │    │  ┌───▼─────────────▼────┐   │   │
│  │   (libpcap)   │───►│  │   Alert Pipeline      │   │   │
│  └──────────────┘    │  └───┬───────────────────┘   │   │
│                       │      │                       │   │
│  ┌──────────────┐    │  ┌──▼──────┐ ┌──────────┐  │   │
│  │  iptables     │◄──│  │ SQLite  │ │ Notifier │  │   │
│  │  (IPS mode)   │    │  └────────┘ └──────────┘  │   │
│  └──────────────┘    └──────────────────────────────┘   │
│                                                          │
│  Ports: 8080 (HTTP), 8443 (HTTPS)                       │
│  Caps:  NET_RAW (capture), NET_ADMIN (blocking)         │
└─────────────────────────────────────────────────────────┘
         │                    │
    ┌────▼────┐         ┌────▼────┐
    │ Network │         │ Volumes │
    │ Traffic │         │  Data   │
    └─────────┘         └─────────┘
```

### Image Size

| Layer | Approximate Size |
|-------|-----------------|
| Python 3.12-slim base | ~150 MB |
| System packages (libpcap, iptables) | ~30 MB |
| Python dependencies | ~200 MB |
| Frontend build | ~5 MB |
| Application code | ~2 MB |
| **Total** | **~400 MB** |

---

## Ports Reference

| Port | Protocol | Purpose |
|------|----------|---------|
| 8080 | HTTP | API + Dashboard |
| 8443 | HTTPS | API + Dashboard (with SSL) |

---

## Security Notes

- The container runs as **root** by default because packet capture (`libpcap`) and firewall manipulation (`iptables`) require elevated privileges.
- In production, use `--read-only` flag with tmpfs for writable directories.
- Always change default passwords before deploying.
- Use SSL/HTTPS in production.
- Restrict access to the management port (8080) via firewall rules.

---

*FortressX IDPS — Protect your network with one command.*
