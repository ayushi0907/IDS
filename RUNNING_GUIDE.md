# Running Guide (v2.1.0) — How to Run + Use APIs + Add New APIs

## Prerequisites

- **Python**: 3.8+
- **Node.js**: 18+
- **Admin privileges**: required for packet sniffing and firewall rules
- **Npcap (Windows)**: install Npcap with “WinPcap API-compatible mode”

## 1) Backend (FastAPI) — Install & Run

From the project root:

```bash
pip install -r requirements.txt
python -m api.server
```

Backend runs on **`http://localhost:8080`**.

### 1.0 Fix for `bcrypt` / passlib errors (Windows / Python 3.13)

If you previously saw errors like:
- `AttributeError: module 'bcrypt' has no attribute '__about__'`
- `ValueError: password cannot be longer than 72 bytes`

This project now uses **PBKDF2-SHA256** hashing (no bcrypt dependency).

Run:

```bash
pip install -r requirements.txt --upgrade
```

### 1.1 Create `.env` (recommended)

Create a file named **`.env`** in the project root (same folder as `main.py`, `config.json`).

```env
# Auth
ENABLE_AUTH=true
JWT_SECRET_KEY=put-a-long-random-secret-here
JWT_EXPIRE_MINUTES=1440

# Change default passwords without editing code
DEFAULT_ADMIN_PASSWORD=change-this-admin-password
DEFAULT_VIEWER_PASSWORD=change-this-viewer-password

# Optional: threat intel keys
ABUSEIPDB_API_KEY=
VIRUSTOTAL_API_KEY=

# Optional: email via env (overrides config.json)
EMAIL_SMTP_SERVER=smtp.gmail.com
EMAIL_SMTP_PORT=587
EMAIL_USERNAME=
EMAIL_PASSWORD=
EMAIL_RECIPIENT=
```

Generate a strong secret:

```bash
python -c "import secrets; print(secrets.token_urlsafe(32))"
```

### 1.2 Health Check

```bash
curl http://localhost:8080/health
```

## 2) Frontend (React) — Install & Run

From the project root:

```bash
cd web
npm install
npm run dev
```

Frontend runs on **`http://localhost:5173`**.

## 3) Authentication & Using the API

### 3.1 Login to get a JWT token

```bash
curl -X POST http://localhost:8080/api/login ^
  -H "Content-Type: application/json" ^
  -d "{\"username\":\"admin\",\"password\":\"admin123\"}"
```

If you set `DEFAULT_ADMIN_PASSWORD` in `.env`, use that password instead.

The response includes:
- `access_token`

### 3.2 Call protected endpoints using the token

PowerShell example:

```powershell
$token = (Invoke-RestMethod -Method Post -Uri "http://localhost:8080/api/login" -ContentType "application/json" -Body '{"username":"admin","password":"admin123"}').access_token

Invoke-RestMethod -Method Post -Uri "http://localhost:8080/api/start" -Headers @{ Authorization = "Bearer $token" }
Invoke-RestMethod -Method Post -Uri "http://localhost:8080/api/stop"  -Headers @{ Authorization = "Bearer $token" }
```

### 3.3 Endpoints list (current)

- **Public**
  - `GET /` (shows version + auth_enabled)
  - `GET /health`
  - `GET /api/status`
  - `GET /api/stats`
  - `GET /api/alerts?limit=100&alert_type=...&severity=...`
  - `GET /api/blocked-ips`
  - `GET /api/settings`
- **Auth required**
  - `POST /api/login`
  - `GET /api/me`
  - `POST /api/start`
  - `POST /api/stop`
  - `POST /api/block-ip`
  - `POST /api/unblock-ip`
- **Admin required**
  - `POST /api/settings`
  - `DELETE /api/alerts`

## 4) WebSocket (Live Updates)

Frontend connects to:
- `ws://localhost:8080/ws/live`

You can test with any WS client:
- connect and send: `ping`, `status`, `stats`

Server pushes:
- `{ "type": "alert", "data": ... }`
- `{ "type": "stats", "data": ... }`

## 5) How to Add New APIs (FastAPI)

All API routes live in `api/server.py`.

### 5.1 Add a new public GET endpoint

1. Add a Pydantic response model (optional but recommended).
2. Add the route.

Example:

```python
from pydantic import BaseModel

class VersionResponse(BaseModel):
    version: str

@app.get("/api/version", response_model=VersionResponse)
async def api_version():
    return VersionResponse(version="2.1.0")
```

### 5.2 Add an authenticated endpoint

Use `Depends(get_current_user)`:

```python
from fastapi import Depends
from api.auth import get_current_user

@app.post("/api/admin-only-task")
async def admin_task(current_user: dict = Depends(get_current_user)):
    return {"ok": True, "user": current_user["username"]}
```

### 5.3 Add an admin-only endpoint

Use `Depends(require_admin)`:

```python
from fastapi import Depends
from api.auth import require_admin

@app.delete("/api/purge")
async def purge_everything(current_user: dict = Depends(require_admin)):
    return {"ok": True}
```

### 5.4 Add a new request model (POST body)

```python
from pydantic import BaseModel

class MyRequest(BaseModel):
    name: str
    enabled: bool = True

@app.post("/api/my-feature")
async def my_feature(req: MyRequest, current_user: dict = Depends(get_current_user)):
    return {"received": req.model_dump()}
```

## 6) How to Add “New Stuff” cleanly (recommended structure)

When adding a bigger feature, create a new module and import it in `api/server.py`:

- `api/feature_x.py` (new)
  - Pydantic models
  - helper functions
  - optional router (`APIRouter`)

Then mount it:

```python
from api.feature_x import router as feature_x_router
app.include_router(feature_x_router, prefix="/api")
```

## 7) Common Issues

- **Sniffing error / no packets**: run terminal as Administrator and ensure Npcap is installed.
- **401 Unauthorized**: auth is enabled; login first and pass `Authorization: Bearer <token>`.
- **Want old behavior (no auth)**: set `ENABLE_AUTH=false` in `.env` (development only).


