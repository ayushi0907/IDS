# FortressX — Advanced Intrusion Detection & Prevention System

FortressX is a comprehensive, real-time Intrusion Detection and Prevention System (IDPS) designed to monitor network traffic, identify malicious patterns, and automatically mitigate threats. It features a modern React-based dashboard for visualization and management.

## 🚀 Key Features

- **Real-time Traffic Monitoring**: Live capture and analysis of network packets using Scapy with BPF filtering for optimal performance.
- **Advanced Intrusion Detection**: Specialized modules to detect 44+ attack types:
  - **Network Attacks**: SYN Flood, UDP Flood, ICMP Flood, Port Scanning, DoS/DDoS
  - **Application Attacks**: SQL Injection, XSS, Command Injection, Path Traversal
  - **Advanced Threats**: RCE, SSRF, XXE, LDAP Injection, File Upload Attacks
  - **Brute Force**: Excessive connection attempts from a single source
  - **Advanced Signatures**: 224 regex rules across 11 categories (OWASP, CVE, CMS, C2/Malware, IoT/OT, Evasion, Protocol, Auth, Exfiltration)
- **Automated Prevention (IPS)**: Automatic IP blocking via system firewall (Windows Firewall/IPTables).
- **Local ML Engine**: Isolation Forest anomaly detection + Random Forest classifier + composite threat scorer — zero external API dependency.
- **API Security**: JWT-based authentication, role-based access control, rate limiting, security headers.
- **Threat Intelligence**: IP reputation checking via AbuseIPDB and VirusTotal APIs.
- **Interactive Dashboard**:
  - Real-time traffic statistics and live packet feed.
  - Interactive charts for protocol distribution and packet rate.
  - Live alert notifications via WebSockets.
  - Interactive GeoIP world map with Leaflet.
  - Incident timeline and Security Operations Center view.
  - Comprehensive management for blocked IPs and alert history.
- **Enterprise Features**: SIEM export (5 formats), compliance reports (PCI-DSS, SOC 2, HIPAA), threat hunting with IOC management.
- **Smart Notifications**: Email and Telegram alerts for critical security events.
- **Configurable Engine**: Customizable detection thresholds and system settings through the UI.
- **Persistent Logging**: SQLite-backed database for historical analysis and logging.

## 🛠️ Tech Stack

### Backend (Python)
- **FastAPI**: High-performance web framework for the REST API and WebSockets.
- **Scapy**: Powerful packet manipulation and sniffing library with BPF filtering.
- **SQLite**: Reliable local storage for alerts, stats, and configurations.
- **scikit-learn**: Local ML models (Isolation Forest, Random Forest) — no external API.
- **Pydantic**: Robust data validation and settings management.
- **Uvicorn**: Lightning-fast ASGI server implementation.
- **JWT**: Secure authentication and authorization.
- **Threat Intelligence**: AbuseIPDB and VirusTotal integration.

### Frontend (React)
- **React 19**: Modern component-based architecture with Hooks.
- **Vite**: Ultra-fast build tool and development server.
- **Tailwind CSS v4**: Utility-first CSS framework for a sleek, responsive design.
- **Framer Motion**: Fluid animations and interactive transitions.
- **Recharts**: Dynamic visualization for network traffic and statistics.
- **Leaflet**: Interactive GeoIP world map.
- **Lucide React**: Beautifully crafted open-source icons.

## 📋 Prerequisites

- **Python 3.10+**
- **Node.js 18+**
- **Admin/Root Privileges**: Required for packet sniffing and firewall management.
- **Npcap/libpcap**: Required for Scapy packet capture.
  - *Windows*: Install [Npcap](https://nmap.org/npcap/) (Select "Install Npcap in WinPcap API-compatible Mode").
  - *Linux*: `sudo apt-get install libpcap-dev`

## ⚙️ Installation & Setup

### Option A: Docker (Recommended) 🐳

```bash
git clone <repository-url>
cd FortressX
docker compose up -d
```

Open `http://localhost:8080` — API + Dashboard, all-in-one.

> See **[DOCKER.md](DOCKER.md)** for full Docker guide (SSL, production config, networking).

### Option B: Manual Setup

#### 1. Clone the Repository
```bash
git clone <repository-url>
cd FortressX
```

#### 2. Backend Setup
```bash
# Install Python dependencies
pip install -r requirements.txt

# Create environment file for configuration
cp .env.example .env

# Start the FortressX API Server (Requires Admin/Root)
python -m api.server
```

#### 3. Configuration
Create a `.env` file in the project root (or edit the one copied above):
```env
ENABLE_AUTH=true
JWT_SECRET_KEY=your-secret-key-here
JWT_EXPIRE_MINUTES=1440
```

See `MIGRATION_GUIDE.md` for detailed configuration options.

#### 4. Frontend Setup
```bash
cd web
npm install
npm run dev
```

#### 5. Running the Complete System
You can use the provided batch script on Windows:
```bash
.\start_dashboard.bat
```

## 🛡️ Usage

1. **Authentication**: 
   - Default credentials: `admin` / `admin123` (⚠️ CHANGE IN PRODUCTION!)
   - Login via `/api/login` endpoint to get JWT token
   - Or disable auth with `ENABLE_AUTH=false` in `.env` for development

2. **Dashboard**: Access the UI at `http://localhost:5173`.
3. **API Docs**: FastAPI auto-generated docs at `http://localhost:8080/docs`.
4. **Monitoring**: Click "Start Engine" to begin sniffing network traffic.
5. **Alerts**: View real-time security events in the "Alerts" tab.
6. **Blocking**: Manage blocked IPs and unblock them manually if needed in the "Blocked IPs" tab.
7. **System Settings**: Configure email notifications and detection thresholds in the "System" tab.
8. **Threat Intelligence**: Add API keys to `.env` for IP reputation checking.

## 🔒 Security Features (v3.0.0)

- **JWT Authentication**: Secure API access with token-based authentication and token revocation
- **Role-Based Access Control**: Admin and viewer roles
- **Rate Limiting**: 100 requests per minute per IP
- **Security Headers**: X-Content-Type-Options, X-Frame-Options, HSTS, CSP, etc.
- **Environment Variables**: Secure credential storage
- **Password Hashing**: PBKDF2-SHA256 for secure password storage
- **Brute Force Protection**: 5 failed attempts / 5 min lockout
- **Input Validation**: Comprehensive validation and sanitization

## 📄 License

Copyright (c) 2025 Sachin Pareek

This software is proprietary and is the property of Sachin Pareek.
Permission is only granted through the purchase of a license from the developer.
See the LICENSE file for details.

## 📚 Additional Documentation

- **DOCKER.md**: Docker deployment guide (quick start, production, SSL, networking)
- **FEATURES_AND_STRENGTHS.md**: Comprehensive feature list and system strengths
- **SECURITY_REVIEW.md**: Detailed security audit and recommendations
- **SYSTEM_VERIFICATION.md**: System verification report
- **MIGRATION_GUIDE.md**: Guide for upgrading and configuration
- **RUNNING_GUIDE.md**: How to run, use APIs, and add new endpoints
- **REMAINING_WORK.md**: Future roadmap and deferred features
- **PHASE2_IMPLEMENTATION_PLAN.md**: Phase 2 feature plan

## 🆕 What's New in v3.0.0

- ✅ JWT-based API authentication with token revocation
- ✅ Rate limiting and security headers
- ✅ Local ML engine (Isolation Forest + Random Forest + Threat Scorer)
- ✅ 224 advanced signature rules (OWASP, CVE, CMS, IoT, C2, Evasion + 5 more categories)
- ✅ Docker deployment (one-command setup)
- ✅ Threat hunting with IOC management
- ✅ SIEM export (Syslog, CEF, LEEF, JSON, Webhook)
- ✅ Compliance reports (PCI-DSS, SOC 2, HIPAA)
- ✅ Alert correlation engine
- ✅ Interactive GeoIP map
- ✅ Security Operations Center dashboard
- ✅ Enhanced attack detection (44+ attack types)
- ✅ Threat intelligence integration (AbuseIPDB + VirusTotal)
- ✅ Performance optimizations (BPF filtering, WAL mode, caching)
