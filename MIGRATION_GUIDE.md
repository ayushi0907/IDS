# Migration Guide - Upgrading to FortressX v3.0.0

This guide helps you upgrade from version 2.0.0 to 2.1.0 with all the new security and performance enhancements.

## Prerequisites

1. Backup your existing `config.json` and `ids.db`
2. Ensure Python 3.8+ is installed
3. Have admin/root privileges for packet sniffing

## Step 1: Update Dependencies

```bash
pip install -r requirements.txt --upgrade
```

This will install:
- `python-dotenv` - Environment variable support
- `pyjwt` - JWT authentication
- `passlib[bcrypt]` - Password hashing
- `cryptography` - Encryption support
- `prometheus-client` - Metrics (optional)
- `structlog` - Structured logging (optional)
- `geoip2` - Geolocation (optional)

## Step 2: Create Environment File

Create a `.env` file in the project root:

```bash
cp .env.example .env  # If .env.example exists
# Or create manually:
```

Add to `.env`:

```env
# Authentication (REQUIRED for production)
ENABLE_AUTH=true
JWT_SECRET_KEY=generate-a-random-secret-key-here
JWT_EXPIRE_MINUTES=1440
DEFAULT_ADMIN_PASSWORD=change-this-admin-password
DEFAULT_VIEWER_PASSWORD=change-this-viewer-password

# Email Configuration (optional - can use config.json)
EMAIL_SMTP_SERVER=smtp.gmail.com
EMAIL_SMTP_PORT=587
EMAIL_USERNAME=your-email@gmail.com
EMAIL_PASSWORD=your-app-password
EMAIL_RECIPIENT=recipient@example.com

# Threat Intelligence (optional)
ABUSEIPDB_API_KEY=your-key-here
VIRUSTOTAL_API_KEY=your-key-here
```

**⚠️ IMPORTANT:** Generate a strong JWT_SECRET_KEY:
```bash
python -c "import secrets; print(secrets.token_urlsafe(32))"
```

## Step 3: Update Configuration

Your existing `config.json` will continue to work. Environment variables will override config.json values.

**Recommended:** Move sensitive data from `config.json` to `.env`:
- Email passwords
- API keys
- Database credentials

## Step 4: Default User Accounts

The system now includes default user accounts:

- **Admin:** `admin` / `admin123` (or `DEFAULT_ADMIN_PASSWORD` from `.env`) (CHANGE THIS!)
- **Viewer:** `viewer` / `viewer123` (or `DEFAULT_VIEWER_PASSWORD` from `.env`) (CHANGE THIS!)

**⚠️ SECURITY:** Change these passwords immediately in production!

To change passwords, you can:
1. Set `DEFAULT_ADMIN_PASSWORD` and `DEFAULT_VIEWER_PASSWORD` in `.env` (recommended)
2. Modify `api/auth.py` and regenerate hashes
2. Use the API to update (requires admin access)
3. Wait for future user management UI

## Step 5: Test Authentication

### Option A: Disable Authentication (Development)

In `.env`:
```env
ENABLE_AUTH=false
```

This allows existing code to work without authentication.

### Option B: Use Authentication (Production)

1. Start the API server:
```bash
python -m api.server
```

2. Login to get token:
```bash
curl -X POST http://localhost:8080/api/login \
  -H "Content-Type: application/json" \
  -d '{"username": "admin", "password": "admin123"}'
```

3. Use token in requests:
```bash
curl -X POST http://localhost:8080/api/start \
  -H "Authorization: Bearer YOUR_TOKEN_HERE"
```

## Step 6: Update Frontend (Optional)

If your frontend makes API calls, update to include authentication:

```javascript
// Login first
const loginResponse = await fetch('http://localhost:8080/api/login', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ username: 'admin', password: 'admin123' })
});

const { access_token } = await loginResponse.json();

// Use token in subsequent requests
const response = await fetch('http://localhost:8080/api/status', {
  headers: { 'Authorization': `Bearer ${access_token}` }
});
```

## Step 7: Verify Installation

1. Check health endpoint:
```bash
curl http://localhost:8080/health
```

2. Test authentication:
```bash
curl http://localhost:8080/api/status
# Should return 401 if auth enabled
```

3. Login and test:
```bash
# Get token
TOKEN=$(curl -s -X POST http://localhost:8080/api/login \
  -H "Content-Type: application/json" \
  -d '{"username": "admin", "password": "admin123"}' | jq -r .access_token)

# Use token
curl -H "Authorization: Bearer $TOKEN" http://localhost:8080/api/status
```

## Breaking Changes

### API Endpoints Now Require Authentication

The following endpoints now require authentication:
- `POST /api/start` - Start IDS
- `POST /api/stop` - Stop IDS
- `POST /api/block-ip` - Block IP
- `POST /api/unblock-ip` - Unblock IP
- `POST /api/settings` - Update settings (requires admin)
- `DELETE /api/alerts` - Clear alerts (requires admin)

### Read-Only Endpoints (No Auth Required)

These endpoints remain accessible without authentication:
- `GET /api/status` - Get status
- `GET /api/stats` - Get statistics
- `GET /api/alerts` - Get alerts
- `GET /api/blocked-ips` - Get blocked IPs
- `GET /api/settings` - Get settings

**Note:** You can disable authentication entirely with `ENABLE_AUTH=false` in `.env`

## New Features Available

### 1. Threat Intelligence
Add API keys to `.env` to enable IP reputation checking:
```env
ABUSEIPDB_API_KEY=your-key
VIRUSTOTAL_API_KEY=your-key
```

### 2. Enhanced Detection
New attack signatures are automatically active:
- Command Injection
- File Upload Attacks
- LDAP Injection
- XXE Attacks
- RCE Detection
- SSRF Detection
- UDP Flood
- ICMP Flood

### 3. Performance Improvements
- BPF filtering reduces CPU usage
- Better database connection management
- Rate limiting prevents API abuse

## Rollback Plan

If you need to rollback:

1. Remove `.env` file
2. Set `ENABLE_AUTH=false` in environment or remove auth checks
3. Restore previous `requirements.txt`
4. Reinstall old dependencies

## Troubleshooting

### "Module not found" errors
```bash
pip install -r requirements.txt
```

### Authentication not working
- Check `.env` file exists
- Verify `JWT_SECRET_KEY` is set
- Check `ENABLE_AUTH` value (true/false)

### Rate limiting issues
- Health endpoint (`/health`) is exempt
- Adjust limits in `api/middleware.py` if needed
- Check IP-based limiting isn't blocking legitimate users

### Database errors
- Ensure `ids.db` file exists and is writable
- Check file permissions
- Backup before upgrading

## Support

For issues or questions:
1. Check `IMPLEMENTATION_STATUS.md` for feature details
2. Review `UPGRADE_PLAN.md` for full upgrade roadmap
3. Check GitHub issues for known problems

---

**Version:** 2.1.0  
**Migration Date:** 2024

