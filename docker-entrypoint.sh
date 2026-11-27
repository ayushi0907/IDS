#!/bin/bash
# ============================================
# FortressX IDPS — Docker Entrypoint
# ============================================
set -e

echo ""
echo "  ╔════════════════════════════════════════╗"
echo "  ║   FortressX IDPS v3.0.0               ║"
echo "  ║   Intrusion Detection & Prevention     ║"
echo "  ║   Docker Container                     ║"
echo "  ╚════════════════════════════════════════╝"
echo ""

# ---- Use mounted .env or fallback to .env.docker ----
if [ ! -f /app/.env ]; then
    echo "[FortressX] No .env mounted — using defaults from .env.docker"
    cp /app/.env.docker /app/.env
fi

# ---- Generate JWT secret if not set ----
if ! grep -q "JWT_SECRET_KEY=.\+" /app/.env 2>/dev/null; then
    JWT_KEY=$(python3 -c "import secrets; print(secrets.token_hex(32))")
    echo "JWT_SECRET_KEY=$JWT_KEY" >> /app/.env
    echo "[FortressX] Generated new JWT secret key"
fi

# ---- Check network capabilities ----
if capsh --print 2>/dev/null | grep -q "cap_net_raw"; then
    echo "[FortressX] ✓ NET_RAW capability detected — packet capture enabled"
else
    echo "[FortressX] ⚠ No NET_RAW capability — packet capture may fail"
    echo "            Run with: --cap-add=NET_RAW --network=host"
fi

if capsh --print 2>/dev/null | grep -q "cap_net_admin"; then
    echo "[FortressX] ✓ NET_ADMIN capability detected — IPS mode (active blocking)"
else
    echo "[FortressX] ⚠ No NET_ADMIN capability — IDS mode only (detection)"
    echo "            Run with: --cap-add=NET_ADMIN for IPS mode"
fi

# ---- Serve React frontend via FastAPI (if built) ----
if [ -d /app/web/dist ]; then
    echo "[FortressX] ✓ React dashboard found at /app/web/dist"
else
    echo "[FortressX] ⚠ No frontend build found — API-only mode"
fi

# ---- SSL check ----
if [ -f "${SSL_CERTFILE:-/app/certs/fortressx.crt}" ] && [ -f "${SSL_KEYFILE:-/app/certs/fortressx.key}" ]; then
    echo "[FortressX] ✓ SSL certificates detected — HTTPS enabled on :8443"
else
    echo "[FortressX] → HTTP mode on :8080 (mount certs for HTTPS)"
fi

echo ""
echo "[FortressX] Starting server..."
echo "  API:       http://localhost:8080"
echo "  API Docs:  http://localhost:8080/docs"
echo "  Dashboard: http://localhost:8080 (static build)"
echo "  Login:     admin / admin123 (change in .env!)"
echo ""

# ---- Execute CMD ----
exec "$@"
