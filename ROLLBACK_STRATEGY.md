# Rollback Strategy - AI Assessment System

**Document Version:** 1.0  
**Last Updated:** November 14, 2025  
**Application:** AI Assessment System  
**Repository:** ai-assessor

---

## Table of Contents

1. [Overview](#overview)
2. [Pre-Deployment Checklist](#pre-deployment-checklist)
3. [Deployment Strategy](#deployment-strategy)
4. [Rollback Triggers](#rollback-triggers)
5. [Step-by-Step Rollback Procedures](#step-by-step-rollback-procedures)
6. [Environment-Specific Rollback](#environment-specific-rollback)
7. [Post-Rollback Validation](#post-rollback-validation)
8. [Communication Plan](#communication-plan)
9. [Recovery Time Objectives](#recovery-time-objectives)

---

## Overview

The rollback strategy defines the process to revert the AI Assessment System to a previous, stable state if a deployment introduces critical issues such as:

- Application crashes or unresponsive services
- Database corruption or data loss
- API integration failures
- Performance degradation
- Security vulnerabilities
- Broken authentication/authorization
- Frontend rendering errors preventing user access

### Key Principles

- **Speed**: Minimize downtime by having predefined rollback steps
- **Safety**: Preserve data integrity and prevent further damage
- **Clarity**: Ensure team members understand exactly what to do
- **Testability**: All rollback procedures should be tested before production use

---

## Pre-Deployment Checklist

Before each deployment, ensure the following are completed:

### Backup Procedures

- [ ] **Database Backup**
  - Execute full SQLite database backup
  - Store with timestamp: `db-backup-YYYY-MM-DD-HHMMSS.sqlite`
  - Verify backup integrity with `sqlite3 db.sqlite ".schema"` and record row counts

- [ ] **Code Snapshot**
  - Tag the current stable version: `git tag -a v<version> -m "Release notes"`
  - Document commit SHA for quick reference
  - Ensure all code is committed to Git

- [ ] **Environment Configuration**
  - Export current `.env` variables (without secrets)
  - Document API keys version/rotation status
  - Record OpenAI API key version and rate limits

- [ ] **Deployment Artifacts**
  - Build frontend: `npm run build` → verify output in `frontend/dist/`
  - Bundle backend dependencies
  - Create deployment manifest with component versions

### Documentation

- [ ] Create a "Pre-Deployment Report" including:
  - Deployment date/time
  - Release version number
  - Files changed (provide `git diff` output)
  - Database migrations applied
  - Breaking changes or compatibility notes
  - Team members involved in deployment

---

## Deployment Strategy

### Staging Environment Deployment

1. **Deploy to staging first**
   ```bash
   # Pull latest code
   git pull origin <branch>
   
   # Install/update dependencies
   npm install
   cd backend && npm install && cd ..
   cd frontend && npm install && cd ..
   
   # Build frontend
   cd frontend && npm run build && cd ..
   
   # Run database migrations
   cd backend && npx prisma migrate deploy && cd ..
   
   # Start services
   npm run dev:staging
   ```

2. **Run smoke tests**
   - Verify API endpoints respond
   - Test database connectivity
   - Confirm OpenAI API integration
   - Validate authentication flow

3. **Performance baseline**
   - Record response times
   - Monitor CPU and memory usage
   - Document any anomalies

### Production Environment Deployment

1. **Scale down old services** (if using containers/multiple instances)
   ```bash
   # Keep one instance of previous version running
   docker update --cpus="0.5" <previous-container-id>
   ```

2. **Deploy new version alongside previous**
   - Use blue-green deployment pattern if possible
   - Run new version on separate port/instance
   - Maintain traffic routing to old version

3. **Gradual traffic migration** (canary deployment)
   - Route 10% traffic to new version
   - Monitor metrics for 15 minutes
   - Increase to 50%, monitor 15 minutes
   - Full traffic switch if no issues

---

## Rollback Triggers

### Critical Issues Requiring Immediate Rollback

**Automatic Triggers** (rollback within 5 minutes):

- [ ] Application error rate > 5% over 2 minutes
- [ ] API response time > 5 seconds (p95 latency)
- [ ] Database connection pool exhaustion
- [ ] Zero successful requests for 1 minute
- [ ] Out of memory errors on backend

**Manual Triggers** (decision made by incident commander):

- [ ] Security vulnerability discovered post-deployment
- [ ] Data integrity issues detected
- [ ] Core feature completely non-functional
- [ ] Authentication system failure
- [ ] Third-party API integration failure (OpenAI)
- [ ] User-reported critical data loss

### Escalation Matrix

| Issue Severity | Decision Maker | Time to Decide | Approval Required |
|---|---|---|---|
| Critical | On-call Engineer | < 5 min | Lead Developer |
| Major | Tech Lead | < 15 min | Product Manager |
| Minor | Developer | < 30 min | Tech Lead |

---

## Step-by-Step Rollback Procedures

### Phase 1: Immediate Actions (< 2 minutes)

#### Step 1: Declare Incident and Activate Rollback

1. **Notify the team immediately**
   ```bash
   # Send alert to Slack/communication channel
   "@channel INCIDENT: Initiating rollback to previous version"
   ```

2. **Assign roles**
   - Incident Commander: oversees the rollback
   - Communications Lead: updates stakeholders
   - Technical Lead: executes rollback steps
   - Validator: verifies post-rollback health

3. **Document start time**
   ```bash
   ROLLBACK_START=$(date '+%Y-%m-%d %H:%M:%S')
   echo "Rollback initiated at: $ROLLBACK_START"
   ```

#### Step 2: Stop New Deployments

```bash
# Prevent accidental new deployments
git remote set-url origin <read-only-url>  # Or use branch protection

# Cancel any in-progress CI/CD pipelines
# (Manual action in GitHub Actions, GitLab CI, etc.)
```

### Phase 2: Code Rollback (2-5 minutes)

#### Step 3: Revert to Previous Version

**Option A: Using Git Tags (Recommended)**

```bash
# Navigate to repository root
cd /workspaces/ai-assessor

# List previous stable versions
git tag -l --sort=-version:refname | head -10

# Check out previous stable version
PREVIOUS_TAG="v1.0.0"  # Replace with actual previous tag
git fetch origin
git checkout $PREVIOUS_TAG

# Verify we're on correct version
git describe --tags
git log --oneline -5
```

**Option B: Using Git Commit SHA**

```bash
# Find the commit SHA before the bad deployment
git log --oneline | grep "stable\|release" | head -5

# Check out specific commit
STABLE_COMMIT="abc123def"  # Replace with actual commit
git checkout $STABLE_COMMIT

# Verify checkout
git log --oneline -1
```

**Option C: Using Git Revert (for published commits)**

```bash
# If code is already pushed and needs to be reverted
git revert HEAD --no-edit

# Verify revert commit
git log --oneline -3
```

#### Step 4: Verify Code Integrity

```bash
# Confirm previous version loaded
git show HEAD:backend/app.js | head -20
git show HEAD:frontend/vite.config.ts | head -20

# Check for any uncommitted changes
git status

# If there are changes, abort and investigate
if [ -n "$(git status --porcelain)" ]; then
  echo "ERROR: Uncommitted changes detected"
  exit 1
fi
```

### Phase 3: Dependency and Build Rollback (5-10 minutes)

#### Step 5: Reinstall Dependencies

```bash
# Backend dependencies
cd /workspaces/ai-assessor/backend
rm -rf node_modules package-lock.json
npm install

# Frontend dependencies
cd /workspaces/ai-assessor/frontend
rm -rf node_modules package-lock.json
npm install

# Return to root
cd /workspaces/ai-assessor
```

#### Step 6: Rebuild Frontend

```bash
cd /workspaces/ai-assessor/frontend

# Clean build
rm -rf dist/
npm run build

# Verify build output
if [ ! -d "dist" ] || [ -z "$(ls -A dist)" ]; then
  echo "ERROR: Frontend build failed or dist is empty"
  exit 1
fi

echo "Frontend build successful"
cd /workspaces/ai-assessor
```

### Phase 4: Database Rollback (10-15 minutes)

#### Step 7: Restore Database

**Option A: Restore from Pre-Deployment Backup (Safest)**

```bash
# Locate the backup taken before deployment
BACKUP_FILE="db-backup-YYYY-MM-DD-HHMMSS.sqlite"
cd /workspaces/ai-assessor/backend

# Stop backend service
pkill -f "node app.js" || true
sleep 2

# Verify no locks on database
lsof | grep -i database || true

# Restore backup
cp "backups/$BACKUP_FILE" "./prisma/dev.sqlite"

# Verify database integrity
sqlite3 ./prisma/dev.sqlite "SELECT COUNT(*) as table_count FROM sqlite_master WHERE type='table';"

echo "Database restored from backup"
```

**Option B: Database Migration Rollback (if using Prisma migrations)**

```bash
# List previous migrations
cd /workspaces/ai-assessor/backend
npx prisma migrate status

# Rollback to previous migration (one step back)
npx prisma migrate resolve --rolled-back <migration-name>

# Or rollback to specific point
npx prisma migrate deploy --skip-missing

# Verify migration status
npx prisma migrate status
```

**Option C: Manual Query Reversal (for small changes)**

```bash
# Only if database schema/data rollback is needed
sqlite3 /workspaces/ai-assessor/backend/prisma/dev.sqlite

# Example rollback queries
-- Undo recent data modifications:
DELETE FROM artifacts WHERE created_at > '2025-11-14 10:00:00';
DELETE FROM scores WHERE created_at > '2025-11-14 10:00:00';

-- Verify data
SELECT COUNT(*) FROM artifacts;
SELECT COUNT(*) FROM scores;

-- Exit
.exit
```

#### Step 8: Validate Database Consistency

```bash
# Check data integrity
sqlite3 /workspaces/ai-assessor/backend/prisma/dev.sqlite

-- Verify table structures match expectations
.schema

-- Check for orphaned records
SELECT COUNT(*) FROM artifacts;
SELECT COUNT(*) FROM scores;
SELECT COUNT(*) FROM rubrics;

-- Spot check recent entries
SELECT * FROM artifacts ORDER BY created_at DESC LIMIT 5;

.exit

echo "Database validation complete"
```

### Phase 5: Environment Configuration Rollback (15-20 minutes)

#### Step 9: Restore Environment Variables

```bash
# Restore previous .env configuration
cd /workspaces/ai-assessor

# Verify .env backup exists
if [ ! -f ".env.backup.pre-deployment" ]; then
  echo "WARNING: No .env backup found. Please restore manually."
  exit 1
fi

# Restore .env
cp .env.backup.pre-deployment .env

# Verify critical variables are set
if grep -q "OPENAI_API_KEY" .env && \
   grep -q "DATABASE_URL" .env; then
  echo ".env restoration successful"
else
  echo "ERROR: Critical .env variables missing"
  exit 1
fi
```

### Phase 6: Service Restart and Verification (20-25 minutes)

#### Step 10: Start Backend Service

```bash
cd /workspaces/ai-assessor/backend

# Start backend
npm run dev > backend.log 2>&1 &
BACKEND_PID=$!

echo "Backend started with PID: $BACKEND_PID"

# Wait for service to initialize
sleep 5

# Verify process is running
if ps -p $BACKEND_PID > /dev/null; then
  echo "Backend process is running"
else
  echo "ERROR: Backend process failed to start"
  cat backend.log
  exit 1
fi
```

#### Step 11: Verify Backend Connectivity

```bash
# Check health endpoint
for i in {1..10}; do
  HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/api/health || echo "000")
  
  if [ "$HTTP_CODE" = "200" ]; then
    echo "✓ Backend health check passed"
    break
  else
    echo "Attempt $i: Health check returned $HTTP_CODE, retrying..."
    sleep 2
  fi
done

# Test database connectivity
curl -s http://localhost:3000/api/artifacts | head -c 100
echo -e "\n✓ Backend API responding"
```

#### Step 12: Serve Frontend

```bash
# Option A: Static file server (for production-like setup)
cd /workspaces/ai-assessor/frontend
python3 -m http.server 8000 > frontend.log 2>&1 &
FRONTEND_PID=$!

echo "Frontend started with PID: $FRONTEND_PID"
sleep 3

# Verify frontend is serving
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:8000/index.html)
if [ "$HTTP_CODE" = "200" ]; then
  echo "✓ Frontend is serving"
else
  echo "ERROR: Frontend not responding"
  exit 1
fi

# Option B: Vite dev server (for development)
# cd /workspaces/ai-assessor/frontend && npm run dev
```

---

## Environment-Specific Rollback

### Local Development Environment

```bash
# 1. Checkout previous version
git checkout <previous-tag-or-commit>

# 2. Reinstall dependencies
npm install && cd backend && npm install && cd ../frontend && npm install && cd ..

# 3. Reset database (development only)
cd backend && rm prisma/dev.sqlite && npx prisma migrate deploy && cd ..

# 4. Restart dev server
npm run dev
```

### Staging Environment

```bash
# 1. SSH into staging server
ssh user@staging.example.com

# 2. Navigate to application directory
cd /var/www/ai-assessor

# 3. Execute main rollback steps
git checkout <previous-tag>
npm install && cd backend && npm install && cd ../frontend && npm install && cd ..

# 4. Restore database from staging backup
cp backups/staging-db-backup.sqlite backend/prisma/prod.sqlite

# 5. Restart services using systemd
sudo systemctl restart ai-assessor-backend
sudo systemctl restart ai-assessor-frontend

# 6. Verify services
sudo systemctl status ai-assessor-backend
sudo systemctl status ai-assessor-frontend
```

### Production Environment

```bash
# 1. Use container orchestration if available (Docker, Kubernetes)
# For Docker Compose:

# Stop current containers
docker-compose down

# Checkout previous version
git checkout <previous-tag>

# Restore database volume from backup
docker exec <volume-container> restore-from-backup <backup-file>

# Bring up previous version
docker-compose up -d

# For Kubernetes:
kubectl rollout undo deployment/ai-assessor-backend
kubectl rollout undo deployment/ai-assessor-frontend
kubectl rollout status deployment/ai-assessor-backend

# 2. If using traditional deployment:
systemctl stop ai-assessor
git checkout <previous-tag>
npm install && npm run build
# Restore database
systemctl start ai-assessor
```

---

## Post-Rollback Validation

### Phase 1: Immediate Validation (0-5 minutes)

#### Check 1: Application Status

```bash
#!/bin/bash
# check-app-health.sh

echo "=== Application Health Check ==="

# Check backend
echo -n "Backend status: "
curl -s http://localhost:3000/api/health || echo "FAIL"

# Check frontend
echo -n "Frontend status: "
curl -s http://localhost:8000/index.html > /dev/null && echo "OK" || echo "FAIL"

# Check database
echo -n "Database status: "
sqlite3 /workspaces/ai-assessor/backend/prisma/dev.sqlite "SELECT COUNT(*) FROM artifacts;" && echo "OK" || echo "FAIL"
```

#### Check 2: Critical User Workflows

```bash
# Test artifact submission API
curl -X POST http://localhost:3000/api/artifacts \
  -H "Content-Type: application/json" \
  -d '{
    "content": "Test submission",
    "rubricId": "critical_thinking_v1",
    "studentName": "Test Student"
  }' | jq .

# Test scoring API
curl -X POST http://localhost:3000/api/score \
  -H "Content-Type: application/json" \
  -d '{
    "artifactId": 1,
    "rubricId": "critical_thinking_v1"
  }' | jq .

# Test artifact retrieval
curl http://localhost:3000/api/artifacts | jq . | head -20
```

#### Check 3: No Error Logs

```bash
# Check for errors in backend logs
tail -50 backend.log | grep -i "error\|exception\|fatal" || echo "✓ No errors found"

# Check system logs for application
journalctl -u ai-assessor -n 50 --no-pager | grep -i "error" || echo "✓ No system errors"
```

### Phase 2: Extended Validation (5-30 minutes)

#### Check 4: Data Integrity

```bash
#!/bin/bash
# validate-data.sh

sqlite3 /workspaces/ai-assessor/backend/prisma/dev.sqlite <<EOF
-- Check for data consistency
SELECT 'Artifacts' as table_name, COUNT(*) as row_count FROM artifacts
UNION
SELECT 'Scores', COUNT(*) FROM scores
UNION
SELECT 'Rubrics', COUNT(*) FROM rubrics;

-- Check for orphaned records
SELECT COUNT(*) as orphaned_scores FROM scores 
  WHERE artifact_id NOT IN (SELECT id FROM artifacts);

-- Verify recent scores are reasonable
SELECT 
  DATE(created_at) as date,
  COUNT(*) as score_count,
  AVG(CAST(score AS FLOAT)) as avg_score
FROM scores
GROUP BY DATE(created_at)
ORDER BY date DESC
LIMIT 7;
EOF
```

#### Check 5: Performance Metrics

```bash
# Measure API response times
ab -n 100 -c 10 http://localhost:3000/api/artifacts

# Monitor system resources
echo "CPU Usage:"
top -bn1 | grep "Cpu(s)" | awk '{print $2}'

echo "Memory Usage:"
free -h | grep Mem

echo "Disk Usage:"
df -h | grep /
```

#### Check 6: OpenAI Integration

```bash
# Test OpenAI API connectivity
curl -X POST http://localhost:3000/api/score \
  -H "Content-Type: application/json" \
  -d '{
    "testText": "This is a test submission to validate AI integration.",
    "rubricId": "critical_thinking_v1"
  }' | jq '.message'
```

### Phase 3: Monitoring Stabilization (30 minutes - 2 hours)

#### Check 7: Set Monitoring Alerts

```bash
# Ensure monitoring is re-enabled for key metrics
# - Error rate < 1%
# - API latency p95 < 2 seconds
# - Database query time < 500ms
# - Server CPU < 60%
# - Server memory < 80%

# Restart monitoring agent if needed
systemctl restart prometheus
systemctl restart grafana-server
```

#### Check 8: Review Application Logs

```bash
# Continuously monitor logs for 30 minutes
tail -f backend.log | grep -E "error|warning|critical"

# Or use structured logging if available
grep "level.*ERROR" backend.log | wc -l
```

---

## Communication Plan

### Immediate Communication (< 5 minutes)

**Notify:**
- Team Slack channel: `@channel ROLLBACK IN PROGRESS: Version X.Y.Z → X.Y.(Z-1)`
- On-call engineer via SMS/phone
- Incident commander

**Message Template:**
```
🚨 INCIDENT: Rollback Initiated
Version: X.Y.Z → X.Y.(Z-1)
Time: YYYY-MM-DD HH:MM:SS UTC
Reason: [Critical issue description]
ETA to Resolution: [estimate]
Status: ONGOING

Updates posted below ⬇️
```

### During Rollback (Every 5-10 minutes)

**Message Template:**
```
📊 Rollback Progress Update
- Phase: [Current phase] (XX/100% complete)
- Backend: [Status]
- Database: [Status]  
- Frontend: [Status]
- Next Step: [Description]
- ETA: [Updated estimate]
```

### Post-Rollback (Immediately after successful rollback)

**Message Template:**
```
✅ ROLLBACK SUCCESSFUL
- Completed at: YYYY-MM-DD HH:MM:SS UTC
- Duration: XX minutes
- Current Version: X.Y.(Z-1)
- Status: All systems operational

Next steps:
1. Root cause analysis of issue
2. Code review of failed deployment
3. Post-mortem meeting scheduled for [date/time]
```

### Status Page Update

If applicable, update public status page:
```
Service Status: MAJOR INCIDENT
"We experienced issues with version X.Y.Z and have rolled back to X.Y.(Z-1). 
Services are being restored. We'll provide updates every 5 minutes."

Resolved: [After successful rollback and validation]
```

---

## Recovery Time Objectives

| Phase | Component | Target Time | Maximum Time |
|---|---|---|---|
| **Incident Response** | Declare rollback | 2 min | 5 min |
| **Code Rollback** | Git checkout & verify | 3 min | 5 min |
| **Dependencies** | NPM reinstall | 3 min | 8 min |
| **Database Restore** | Restore from backup | 5 min | 15 min |
| **Service Start** | Backend + Frontend | 3 min | 5 min |
| **Validation** | Smoke tests | 5 min | 10 min |
| **Total RTO** | End-to-end rollback | 21 min | 45 min |

---

## Runbooks & Automation

### Automated Rollback Script

Create `scripts/rollback.sh`:

```bash
#!/bin/bash
set -e

# Rollback Script for AI Assessment System
# Usage: ./scripts/rollback.sh v1.0.0

ROLLBACK_VERSION=$1
ENVIRONMENT=${2:-development}

if [ -z "$ROLLBACK_VERSION" ]; then
  echo "Usage: $0 <version-tag> [environment]"
  echo "Example: $0 v1.0.0 production"
  exit 1
fi

echo "🔄 Starting rollback to $ROLLBACK_VERSION in $ENVIRONMENT"
echo "Timestamp: $(date)"

# Step 1: Code rollback
echo "📦 Checking out version $ROLLBACK_VERSION..."
git fetch origin
git checkout $ROLLBACK_VERSION

# Step 2: Dependency rollback
echo "📚 Reinstalling dependencies..."
rm -rf backend/node_modules frontend/node_modules
npm install
cd backend && npm install && cd ..
cd frontend && npm install && cd ..

# Step 3: Build frontend
echo "🔨 Building frontend..."
cd frontend && npm run build && cd ..

# Step 4: Database restoration
if [ "$ENVIRONMENT" = "production" ]; then
  echo "💾 Restoring database from backup..."
  BACKUP_FILE=$(ls -t backups/db-backup-*.sqlite 2>/dev/null | head -1)
  if [ ! -z "$BACKUP_FILE" ]; then
    pkill -f "node app.js" || true
    sleep 2
    cp "$BACKUP_FILE" "backend/prisma/prod.sqlite"
    echo "✓ Database restored"
  fi
fi

# Step 5: Start services
echo "🚀 Starting services..."
cd backend && npm run dev > backend.log 2>&1 &
sleep 3

# Step 6: Validation
echo "✅ Running validation checks..."
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/api/health)
if [ "$HTTP_CODE" = "200" ]; then
  echo "✓ Rollback successful!"
else
  echo "✗ Rollback validation failed. HTTP code: $HTTP_CODE"
  exit 1
fi
```

### Making the Script Executable

```bash
chmod +x /workspaces/ai-assessor/scripts/rollback.sh
```

### Usage

```bash
# Rollback to previous version in development
./scripts/rollback.sh v1.0.0 development

# Rollback to specific version in production
./scripts/rollback.sh v0.9.5 production
```

---

## Testing the Rollback Strategy

### Quarterly Rollback Drill

Schedule a rollback test every quarter:

1. **Pre-drill** (1 week before)
   - Announce rollback drill to team
   - Document current version
   - Create backup

2. **Drill Execution**
   - Execute rollback procedure in staging
   - Time each phase
   - Document any deviations

3. **Post-drill**
   - Document results
   - Identify improvements
   - Update this document
   - Share lessons learned

### Validation Checklist

- [ ] Rollback script executes without errors
- [ ] All services start successfully
- [ ] Health checks pass
- [ ] Critical APIs respond correctly
- [ ] Database data is consistent
- [ ] No data loss detected
- [ ] Team can communicate clearly
- [ ] RTO targets are met

---

## Appendix: Troubleshooting Rollback Issues

### Issue: Git Checkout Fails

**Problem:** `error: Your local changes to the following files would be overwritten by checkout`

**Solution:**
```bash
# Stash uncommitted changes
git stash

# Try checkout again
git checkout <version>

# Or force checkout (⚠️ careful!)
git checkout -f <version>
```

### Issue: Database Restore Fails

**Problem:** `database disk image is malformed`

**Solution:**
```bash
# Check database integrity
sqlite3 /path/to/db.sqlite "PRAGMA integrity_check;"

# Attempt repair
sqlite3 /path/to/db.sqlite ".recover" | sqlite3 /path/to/db.recovered.sqlite

# Use older backup if available
cp backups/older-backup.sqlite backend/prisma/dev.sqlite
```

### Issue: Backend Won't Start

**Problem:** `Port 3000 already in use`

**Solution:**
```bash
# Kill process using port
lsof -ti:3000 | xargs kill -9

# Or use different port
PORT=3001 npm run dev
```

### Issue: Frontend Build Fails

**Problem:** `error during build`

**Solution:**
```bash
# Clear cache and reinstall
cd frontend
rm -rf node_modules dist package-lock.json
npm install
npm run build
```

---

## Sign-Off

| Role | Name | Signature | Date |
|---|---|---|---|
| **Tech Lead** | _______________ | _______________ | _______________ |
| **DevOps Lead** | _______________ | _______________ | _______________ |
| **Product Manager** | _______________ | _______________ | _______________ |

---

## Document Review Schedule

- **Initial Review:** Within 1 week of first production deployment
- **Quarterly Review:** Every 3 months or after major architectural changes
- **Post-Incident Review:** Within 24 hours of any actual rollback
- **Annual Review:** End of fiscal year

---

**Document Owner:** DevOps / Release Engineering Team  
**Last Reviewed:** November 14, 2025  
**Next Review:** February 14, 2026
