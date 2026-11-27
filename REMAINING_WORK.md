# FortressX — Remaining Work & Future Roadmap

This document covers items deferred from the Phase 2 plan, future upgrades, and the PostgreSQL migration path.

---

## Deferred from Phase 2 (Not Implemented)

### 1. Multi-Tenant Support
**Why deferred**: Too complex for single-developer scope. Requires database schema redesign (tenant_id columns on every table), middleware for tenant context injection, per-tenant resource quotas, and tenant-specific dashboard isolation.

**What would be needed**:
- `core/tenant_manager.py` — tenant CRUD, quota management
- Database migration: add `tenant_id` column to alerts, blocked_ips, settings, users
- Middleware to extract tenant context from JWT
- Tenant-aware queries in all DB methods
- Per-tenant config isolation

**Estimated effort**: 2-3 weeks

---

### 2. Distributed Architecture
**Why deferred**: Requires infrastructure beyond single-server deployment (message queue, Redis, load balancer). Not practical without DevOps support.

**What would be needed**:
- **Message Queue** (RabbitMQ or Kafka) — for alert processing pipeline, async event correlation, notification delivery
- **Redis** — shared session store, distributed cache, rate limiting
- **Service Discovery** — Consul or etcd for multi-node awareness
- **Leader Election** — for singleton tasks (report scheduler, model training)
- **Docker Compose / Kubernetes** manifests

**Estimated effort**: 4-6 weeks

---

### 3. High Availability
**Why deferred**: Depends on distributed architecture and PostgreSQL migration.

**What would be needed**:
- Active-passive failover with PostgreSQL streaming replication
- HAProxy or nginx as load balancer
- Heartbeat monitoring between nodes
- Automatic failover scripts
- Shared storage for ML models and config

**Estimated effort**: 3-4 weeks (after distributed arch)

---

### 4. YARA Rule Support
**Why deferred**: Low priority. Current regex-based signature manager covers most use cases.

**What would be needed**:
- `pip install yara-python`
- Parse `.yar` files and compile them
- Scan payloads against YARA rules alongside regex rules
- Import/export YARA rule files

**Estimated effort**: 1 week

---

### 5. STIX/TAXII Threat Feed Integration
**Why deferred**: Medium priority. AbuseIPDB + VirusTotal + manual IOC management covers current needs.

**What would be needed**:
- STIX 2.1 parser (parse indicator objects from JSON bundles)
- TAXII 2.x client for polling threat feeds
- MISP API client for bidirectional IOC sharing
- Feed scheduler (poll feeds every N hours)
- `core/threat_feeds.py`

**Estimated effort**: 2 weeks

---

### 6. PDF/Excel Report Export
**Why deferred**: Requires additional dependency (`fpdf2` or `reportlab` for PDF, `openpyxl` for Excel).

**What would be needed**:
- `pip install fpdf2 openpyxl`
- PDF template: header with logo, summary stats, alert table, compliance scores, charts as embedded images
- Excel template: multi-sheet workbook (summary, alerts, compliance, trends)
- Endpoint: `GET /api/reports/generate?format=pdf`

**Estimated effort**: 1 week

---

### 7. GraphQL API
**Why deferred**: REST API covers all use cases. GraphQL would add complexity without clear benefit for IDPS workflows.

**What would be needed**:
- `pip install strawberry-graphql`
- Schema definitions for Alert, BlockedIP, Incident types
- Resolvers wrapping existing DB methods
- Subscription support for real-time alerts

**Estimated effort**: 2 weeks

---

## Database Upgrade: SQLite → PostgreSQL

### Why Upgrade?
| Factor | SQLite | PostgreSQL |
|--------|--------|------------|
| Concurrent writes | Single writer (WAL helps reads) | Full MVCC, unlimited concurrent writes |
| Data volume | Good up to ~10GB | Handles terabytes |
| Replication | None | Streaming replication, logical replication |
| Full-text search | Basic FTS5 | Advanced GIN/GiST indexes |
| JSON queries | Limited | Native JSONB with indexing |
| Scaling | Single server only | Multi-node, read replicas |
| Backup | File copy | pg_dump, WAL archiving, point-in-time recovery |

### When to Migrate
Migrate when any of these become true:
- Database file exceeds 1-2GB
- Need concurrent API servers (horizontal scaling)
- Need replication / HA
- Multi-tenant support required
- Alert volume exceeds 100K/day

### Migration Plan

#### Step 1: Install PostgreSQL
```bash
# Ubuntu/Debian
sudo apt install postgresql postgresql-client

# Windows
# Download from https://www.postgresql.org/download/windows/

# Create database and user
sudo -u postgres createdb fortressx
sudo -u postgres createuser fortressx_user -P
```

#### Step 2: Add Async PostgreSQL Driver
```bash
pip install asyncpg psycopg2-binary sqlalchemy[asyncio]
```

#### Step 3: Create `database/pg_manager.py`
A new database manager that:
- Uses `psycopg2` (sync) or `asyncpg` (async) instead of `sqlite3`
- Same method signatures as `DatabaseManager` (drop-in replacement)
- Connection pooling via SQLAlchemy or `psycopg2.pool`
- All queries remain parameterized (already safe)

Key changes:
```python
# SQLite                           → PostgreSQL
# ? placeholders                   → %s placeholders
# AUTOINCREMENT                    → SERIAL
# datetime strings                 → TIMESTAMP WITH TIME ZONE
# PRAGMA statements                → pg_settings / ALTER SYSTEM
# VACUUM (manual)                  → autovacuum (automatic)
```

#### Step 4: Data Migration Script
```python
# migrate_to_postgres.py
# 1. Read all data from SQLite
# 2. Connect to PostgreSQL
# 3. Create tables with PostgreSQL DDL
# 4. Bulk insert data
# 5. Verify row counts match
```

#### Step 5: Environment-Based Switching
```python
# In server.py
import os
DB_TYPE = os.getenv("DB_TYPE", "sqlite")  # "sqlite" or "postgres"

if DB_TYPE == "postgres":
    from database.pg_manager import PostgresManager as DatabaseManager
else:
    from database.db_manager import DatabaseManager
```

#### Step 6: Update `.env`
```env
DB_TYPE=postgres
POSTGRES_HOST=localhost
POSTGRES_PORT=5432
POSTGRES_DB=fortressx
POSTGRES_USER=fortressx_user
POSTGRES_PASSWORD=your_secure_password
```

### PostgreSQL Schema
```sql
CREATE TABLE alerts (
    id SERIAL PRIMARY KEY,
    timestamp TIMESTAMPTZ DEFAULT NOW(),
    alert_type VARCHAR(50),
    source_ip INET,
    severity VARCHAR(20),
    message TEXT,
    action_taken VARCHAR(100),
    raw_data JSONB,
    ml_analysis JSONB
);

CREATE INDEX idx_alerts_timestamp ON alerts(timestamp DESC);
CREATE INDEX idx_alerts_source_ip ON alerts(source_ip);
CREATE INDEX idx_alerts_severity ON alerts(severity);
CREATE INDEX idx_alerts_type ON alerts(alert_type);
CREATE INDEX idx_alerts_ip_time ON alerts(source_ip, timestamp DESC);

CREATE TABLE blocked_ips (
    id SERIAL PRIMARY KEY,
    ip_address INET UNIQUE,
    reason TEXT,
    blocked_at TIMESTAMPTZ DEFAULT NOW(),
    expires_at TIMESTAMPTZ,
    blocked_by VARCHAR(50)
);

CREATE TABLE incidents (
    id VARCHAR(50) PRIMARY KEY,
    incident_type VARCHAR(50),
    severity VARCHAR(20),
    status VARCHAR(20) DEFAULT 'active',
    source_ips TEXT[],
    alert_count INTEGER,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE users (
    username VARCHAR(50) PRIMARY KEY,
    hashed_password TEXT NOT NULL,
    role VARCHAR(20) DEFAULT 'viewer',
    enabled BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE settings (
    key VARCHAR(100) PRIMARY KEY,
    value TEXT
);

-- Partitioning for large deployments (PostgreSQL 12+)
-- Partition alerts by month for better performance at scale
CREATE TABLE alerts_partitioned (
    LIKE alerts INCLUDING ALL
) PARTITION BY RANGE (timestamp);

-- Create monthly partitions
CREATE TABLE alerts_2026_01 PARTITION OF alerts_partitioned
    FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');
```

### Estimated Migration Effort
- **pg_manager.py**: 2-3 days (translate all methods)
- **Migration script**: 1 day
- **Testing**: 2 days
- **Total**: ~1 week

---

## Other Future Considerations

| Item | Priority | Notes |
|------|----------|-------|
| Mobile App (iOS/Android) | Low | REST API is ready, just needs native UI |
| Dark/Light theme toggle | Low | Frontend only |
| Customizable dashboards | Medium | Widget-based dashboard builder |
| i18n / multi-language | Low | Frontend string extraction |
| Network topology map | Medium | D3.js force graph from alert IP relationships |
| Email delivery for reports | Medium | Connect ReportScheduler to notifier SMTP |
| Deep packet inspection | High | Payload analysis beyond headers |
| TLS certificate inspection | Medium | Detect expired/self-signed certs |
| Container security scanning | Low | Docker image vulnerability scanning |
