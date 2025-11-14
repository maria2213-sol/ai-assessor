# Incident Response & Rollback Troubleshooting Guide

**Last Updated:** November 14, 2025  
**Version:** 1.0

---

## Table of Contents

1. [Incident Response Process](#incident-response-process)
2. [Rollback Troubleshooting](#rollback-troubleshooting)
3. [Monitoring & Detection](#monitoring--detection)
4. [Emergency Contacts](#emergency-contacts)

---

## Incident Response Process

### Step 1: Detect & Alert

#### Automated Detection

```bash
# Error Rate Spike Detected
ERROR_RATE=$(tail -100 backend.log | grep -c ERROR)
if [ $ERROR_RATE -gt 50 ]; then
  echo "ALERT: High error rate detected"
fi

# Response Time Degradation
SLOW_REQUESTS=$(grep "duration.*[0-9]{4,}ms" backend.log | wc -l)
if [ $SLOW_REQUESTS -gt 10 ]; then
  echo "ALERT: Slow response times detected"
fi

# Database Connection Issues
DB_ERRORS=$(grep -c "ECONNREFUSED\|database.*error" backend.log)
if [ $DB_ERRORS -gt 5 ]; then
  echo "ALERT: Database connectivity issues"
fi
```

#### Manual Detection Checklist

- [ ] Users reporting page doesn't load
- [ ] API endpoints returning 500 errors
- [ ] Response times significantly slower than normal
- [ ] Application features not working
- [ ] Scores not being generated
- [ ] Unable to submit artifacts
- [ ] Login/authentication issues
- [ ] Frontend errors in browser console
- [ ] Database errors in backend logs
- [ ] OpenAI API failures in logs

### Step 2: Declare Incident

**Time:** ________________  
**Detector:** ________________  
**Severity:** [ ] Low [ ] Medium [ ] High [ ] Critical

**Notification:**

```bash
# Send to team immediately
INCIDENT_MSG="🚨 INCIDENT DECLARED
Time: $(date)
Severity: HIGH
Issue: $(echo 'Describe the issue')
Estimated Impact: Users cannot $(echo 'describe what broke')
Next Action: Investigating root cause
Updates in #incidents channel"

# Post to Slack
# Manual: Paste in #incidents channel with @channel mention
```

### Step 3: Gather Information

**Run Diagnostic Script:**

```bash
#!/bin/bash
# incident-diagnostic.sh

echo "=== INCIDENT DIAGNOSTICS ==="
echo "Time: $(date)"
echo ""

echo "--- GIT STATUS ---"
git describe --tags
git log -1 --pretty="%H %ai %B"
echo ""

echo "--- BACKEND STATUS ---"
ps aux | grep -i "node app.js" | grep -v grep
echo ""

echo "--- RECENT ERRORS (Last 50) ---"
tail -50 backend.log | grep -i error
echo ""

echo "--- API HEALTH ---"
curl -s http://localhost:3000/api/health
echo ""

echo "--- DATABASE STATUS ---"
sqlite3 backend/prisma/prod.sqlite "SELECT COUNT(*) FROM sqlite_master WHERE type='table';" 2>&1
echo ""

echo "--- SYSTEM RESOURCES ---"
echo "CPU: $(top -bn1 | grep "Cpu(s)" | awk '{print $2}')"
echo "Memory: $(free -h | grep Mem | awk '{print $3 "/" $2}')"
echo "Disk: $(df -h / | tail -1 | awk '{print $3 "/" $2}')"
echo ""

echo "--- RUNNING PROCESSES ---"
ps aux | grep -E "node|npm" | grep -v grep
```

### Step 4: Initial Assessment

**Question Tree:**

```
Can you access the application?
├─ NO (500 errors / won't load)
│  ├─ Backend logs show errors?
│  │  ├─ YES → Go to Rollback Decision Tree
│  │  └─ NO  → Go to Service Recovery
│  └─ Frontend build issue?
│     ├─ YES → Rebuild frontend
│     └─ NO  → Check CDN / static serving
│
└─ YES (app loads, features broken)
   ├─ Specific feature broken?
   │  ├─ YES → Investigate feature code
   │  └─ NO  → Investigate API responses
   └─ Database accessible?
      ├─ YES → Check query performance
      └─ NO  → Investigate DB connection
```

### Step 5: Rollback Decision

**Make Decision Within 5 Minutes**

| Symptom | Action |
|---|---|
| "Cannot connect to server" | Immediate rollback |
| "Database error" | Immediate rollback |
| "All API endpoints failing" | Immediate rollback |
| "Authentication broken" | Immediate rollback |
| "One feature not working" | Investigate first |
| "Slow response times" | Investigate first |
| "Minor data display issue" | Fix with hotfix |

**Decision Authority:**

- **Critical (Rollback now):** Any on-call engineer
- **Major (Consult tech lead):** Lead developer
- **Minor (Investigate first):** Assigned developer

---

## Rollback Troubleshooting

### Issue 1: Automated Rollback Fails to Start

**Symptoms:**
- Script exits with error
- Services don't stop
- Old version still running

**Diagnosis:**

```bash
# Check if script is executable
ls -l scripts/rollback.sh

# Test git checkout
cd /workspaces/ai-assessor
git fetch origin --tags
git tag -l | head -5

# Check for uncommitted changes
git status
```

**Solution:**

```bash
# Option 1: Manual permissions fix
chmod +x scripts/rollback.sh

# Option 2: Fetch tags
git fetch origin --tags

# Option 3: Stash changes
git stash

# Option 4: Run with force flag
./scripts/rollback.sh v1.0.0 production --force
```

### Issue 2: Git Checkout Fails

**Error:** `error: Your local changes to the following files would be overwritten by checkout`

**Solution:**

```bash
# Option 1: Stash uncommitted changes
git stash
git checkout v1.0.0

# Option 2: Force checkout (⚠️ be careful!)
git checkout -f v1.0.0

# Option 3: Clean working directory
git clean -fd  # Remove untracked files
git checkout -f v1.0.0

# Verify checkout successful
git describe --tags  # Should show v1.0.0
```

### Issue 3: NPM Install Hangs or Fails

**Error:** `npm ERR! unable to resolve dependency tree`

**Solution:**

```bash
# Option 1: Clear npm cache
npm cache clean --force

# Option 2: Use legacy peer deps
npm install --legacy-peer-deps

# Option 3: Remove lock file and reinstall
rm -f package-lock.json
npm install

# Option 4: Nuclear option (use with caution)
cd backend && rm -rf node_modules package-lock.json
npm install --no-save

# Verify installation
npm ls --depth=0
```

### Issue 4: Database Restore Fails

**Error:** `database disk image is malformed`

**Diagnosis:**

```bash
# Check database integrity
sqlite3 /path/to/db.sqlite "PRAGMA integrity_check;"

# Check file size
ls -lh /path/to/db.sqlite

# Check for locks
lsof | grep sqlite
```

**Solution:**

```bash
# Option 1: Use older backup
ls -lt backups/db-backup-*.sqlite | head -5
# Pick second-newest backup
cp backups/db-backup-SECOND-NEWEST.sqlite backend/prisma/prod.sqlite

# Option 2: Repair database
sqlite3 /path/to/db.sqlite ".recover" | sqlite3 /path/to/db.recovered.sqlite
mv /path/to/db.recovered.sqlite /path/to/db.sqlite

# Option 3: Reset to last known good state
# If using Prisma migrations:
cd backend
npx prisma migrate resolve --rolled-back <migration-name>
npx prisma migrate deploy

# Verify database
sqlite3 backend/prisma/prod.sqlite "SELECT COUNT(*) FROM artifacts;"
```

### Issue 5: Backend Won't Start

**Error:** `EADDRINUSE: address already in use :::3000`

**Solution:**

```bash
# Find process using port 3000
lsof -i :3000
ps aux | grep -E "node|npm"

# Kill the process
kill -9 <PID>  # Replace <PID> with process ID

# Or find and kill all node processes
pkill -f "node app.js"
pkill -f "npm run dev"

# Verify port is free
netstat -tlnp | grep 3000

# Retry start
cd backend && npm run dev
```

**Error:** `Error: Cannot find module`

**Solution:**

```bash
# Verify dependencies installed
ls -la backend/node_modules | head

# Reinstall from scratch
cd backend
rm -rf node_modules package-lock.json
npm install

# Check for missing dependencies
npm list --all 2>&1 | grep -i "missing\|extraneous"

# Verify package.json is valid
cat package.json | jq . || echo "Invalid JSON"
```

**Error:** `Error: listen EADDRNOTAVAIL`

**Solution:**

```bash
# Try alternative port
PORT=3001 npm run dev

# Or use hostname explicitly
NODE_HOST=localhost npm run dev

# Check environment variables
env | grep -E "PORT|NODE_ENV|DATABASE_URL"

# Verify .env file
cat .env | head -20
```

### Issue 6: Frontend Won't Build

**Error:** `failed during build`

**Diagnosis:**

```bash
# Check Node version
node --version  # Should be >= 14

# Check npm version
npm --version   # Should be >= 6

# Check for build cache
ls -la frontend/ | grep -E "dist|node_modules"
```

**Solution:**

```bash
# Option 1: Clean build
cd frontend
rm -rf dist/ node_modules/ package-lock.json
npm install
npm run build

# Option 2: Debug build
npm run build -- --debug

# Option 3: Check for TypeScript errors
npx tsc --noEmit

# Option 4: Use legacy build
npm run build -- --force
```

### Issue 7: Health Check Fails

**Error:** `curl: (7) Failed to connect to localhost port 3000`

**Solution:**

```bash
# Check if backend is running
ps aux | grep node

# Check port availability
netstat -tlnp | grep 3000

# Try connecting with verbose output
curl -v http://localhost:3000/api/health

# Check backend logs
tail -50 backend.log | grep -i "error\|listening"

# Restart backend
pkill -f "node app.js"
sleep 2
cd backend && npm run dev &
sleep 5

# Retry health check
curl http://localhost:3000/api/health
```

### Issue 8: Database Connection Refused

**Error:** `Error: ECONNREFUSED`

**Solution:**

```bash
# Check database file exists
ls -la backend/prisma/prod.sqlite

# Verify database path in .env
cat .env | grep DATABASE_URL

# Check for database locks
lsof | grep sqlite

# Reset database path
export DATABASE_URL="file:./prisma/prod.sqlite"

# Test connection
cd backend && npx prisma studio

# If database is corrupted, restore backup
cp backups/db-backup-LATEST.sqlite backend/prisma/prod.sqlite
```

### Issue 9: Incomplete Rollback

**Symptoms:**
- Services running but not responding
- Database has old schema but new code
- Mismatched versions between services

**Recovery:**

```bash
# 1. Get status
git describe --tags
npm ls --depth=0
sqlite3 backend/prisma/prod.sqlite "PRAGMA user_version;"

# 2. Full reset if needed
pkill -f "node"
git checkout v<correct-version>
cd backend
rm -rf node_modules
npm install
npx prisma migrate deploy
npm run dev &

# 3. Verify all components match
git log -1 --oneline
npm run dev  # Check version output
```

### Issue 10: Rollback Succeeded but Still Seeing Errors

**Problem:** Old version is deployed, but still getting new version errors

**Diagnosis:**

```bash
# Verify correct version
git describe --tags
git log -1 --pretty="%H"

# Check if multiple backends running
ps aux | grep node

# Check process listening on port
lsof -i :3000

# Look at git history
git log --oneline -10
```

**Solution:**

```bash
# Kill all node processes
pkill -9 -f "node"
pkill -9 -f "npm"

# Verify code is correct
git status  # Should be clean
git log -1  # Should show v<version> commit

# Check for stale file handles
lsof +D /workspaces/ai-assessor/backend | grep "node" || echo "None"

# Restart services
cd backend && npm run dev &
sleep 5
curl http://localhost:3000/api/health
```

---

## Monitoring & Detection

### Real-Time Monitoring

**Script: monitor.sh**

```bash
#!/bin/bash
# Continuous monitoring script

echo "Starting real-time monitoring..."
echo "Press Ctrl+C to stop"
echo ""

while true; do
  clear
  echo "=== AI Assessment System Monitoring ==="
  echo "Time: $(date '+%Y-%m-%d %H:%M:%S')"
  echo ""
  
  # Status
  if pgrep -f "node app.js" > /dev/null; then
    echo "✓ Backend: RUNNING"
  else
    echo "✗ Backend: STOPPED"
  fi
  
  # Health check
  HEALTH=$(curl -s -w "%{http_code}" http://localhost:3000/api/health)
  echo "✓ API Health: $HEALTH"
  
  # Recent errors
  ERROR_COUNT=$(tail -20 backend.log | grep -c ERROR)
  echo "  Errors (last 20 lines): $ERROR_COUNT"
  
  # Resources
  echo ""
  echo "System Resources:"
  top -bn1 | grep "Cpu(s)" | awk '{print "  CPU: " $2}'
  free -h | grep Mem | awk '{print "  Memory: " $3 "/" $2}'
  
  echo ""
  echo "Refreshing in 10 seconds..."
  sleep 10
done
```

### Alert Triggers

| Metric | Threshold | Action |
|---|---|---|
| Error Rate | > 5% in 2 min | Page on-call |
| API Latency p95 | > 5 seconds | Investigate |
| Database Errors | > 10 in 5 min | Check DB |
| CPU Usage | > 80% | Scale up |
| Memory Usage | > 90% | Restart service |
| Failed Health Checks | > 3 consecutive | Rollback |

---

## Emergency Contacts

### On-Call Escalation

**Level 1: Tech Lead**
- Decision maker for rollback
- 15-minute response SLA
- Can authorize emergency fixes

**Level 2: DevOps Lead**
- Executes deployment/rollback
- Manages infrastructure
- 10-minute response SLA

**Level 3: Product Manager**
- Customer communication
- Business decision guidance
- 30-minute response SLA

### Slack Channels

- `#incidents` - Critical issues
- `#deployments` - Deployment notifications
- `#devops` - Infrastructure discussions
- `#development` - General updates

### Communication Protocol

1. **Incident Declared (Minute 0)**
   - Post in `#incidents` with `@channel`
   - Include: What, When, Impact

2. **Updates (Every 5 minutes)**
   - Current status in thread
   - ETA to resolution
   - Actions taken

3. **Resolution (After fix)**
   - Confirmed working status
   - Duration of outage
   - Root cause (if known)

4. **Post-Incident (Within 24 hours)**
   - Root cause analysis document
   - Action items
   - Lessons learned

---

## Quick Reference: When to Rollback

| Scenario | Decision | Timeframe |
|---|---|---|
| Application crashes on startup | **ROLLBACK** | Immediate |
| All API endpoints return 500 | **ROLLBACK** | Immediate |
| Database won't connect | **ROLLBACK** | Immediate |
| Authentication completely broken | **ROLLBACK** | Immediate |
| Data appears corrupted | **ROLLBACK** | Immediate |
| One feature not working | **INVESTIGATE** | 5-15 min |
| API response time increased 10% | **INVESTIGATE** | 15-30 min |
| Minor UI rendering issue | **HOTFIX** | Next release |

---

## Testing Rollback Procedures

### Quarterly Rollback Drill

```bash
# Schedule: Every 3 months (first Monday)
# Duration: 30-45 minutes
# Environment: Staging (not production)

# 1. Announce drill
# 2. Execute rollback.sh in staging
# 3. Document timing of each phase
# 4. Identify any blockers
# 5. Update procedures if needed
# 6. Share results with team
```

### Rollback Drill Checklist

- [ ] All prerequisites ready
- [ ] Team notified
- [ ] Backup verified
- [ ] Rollback script tested
- [ ] Timing recorded
- [ ] All phases successful
- [ ] Validation passed
- [ ] Issues documented
- [ ] Procedures updated

---

**Last Reviewed:** November 14, 2025  
**Next Review:** February 14, 2026  
**Owner:** DevOps Team
