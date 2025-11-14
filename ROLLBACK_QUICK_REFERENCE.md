# Rollback Quick Reference Runbook

**Last Updated:** November 14, 2025

---

## 🚨 EMERGENCY ROLLBACK QUICK START

**If production is down and you need immediate action:**

```bash
# 1. Get to the repository
cd /workspaces/ai-assessor

# 2. Find the previous stable version
git tag -l | sort -V | tail -5

# 3. Run automated rollback (FAST)
./scripts/rollback.sh v<previous-version> production

# 4. Monitor logs
tail -f backend-rollback.log
```

**Estimated Time:** 15-30 minutes

---

## Pre-Deployment Checklist (Do This BEFORE Every Deployment)

```bash
# 1. Create backup
./scripts/backup.sh production

# 2. Tag current version
git tag -a v$(date +%Y%m%d_%H%M%S) -m "Pre-deployment snapshot"

# 3. Verify backups exist
ls -lh backups/ | grep "$(date +%Y-%m-%d)"
```

---

## Rollback Decision Tree

```
Issue Detected?
│
├─ YES: Is it critical? (Users can't access app / Data is corrupted)
│  │
│  ├─ YES → Declare Incident → Run Rollback NOW
│  │         (5 min decision time)
│  │
│  └─ NO  → Investigate first → Decide within 30 minutes
│           Consider hotfix vs rollback
│
└─ NO → Monitor for 1 hour → Document findings
```

---

## Step-by-Step Rollback (Manual)

### Minute 1-2: Decision & Alert
```bash
# Declare incident
echo "@channel INCIDENT: Rolling back from vX to vY" > /tmp/incident.txt

# Document issue
git log -1 --pretty="%H %B" > /tmp/failed-deploy.txt
```

### Minute 2-5: Code Revert
```bash
# Stop services
pkill -f "node app.js"

# Revert code
git checkout v<stable-version>
git log -1 --oneline  # Verify
```

### Minute 5-10: Rebuild
```bash
# Backend
cd backend && rm -rf node_modules && npm install

# Frontend  
cd ../frontend && rm -rf node_modules && npm install && npm run build
```

### Minute 10-15: Database
```bash
# Restore from backup
cp backups/db-backup-LATEST.sqlite backend/prisma/prod.sqlite

# Verify
sqlite3 backend/prisma/prod.sqlite "SELECT COUNT(*) FROM artifacts;"
```

### Minute 15-20: Start Services
```bash
# Backend
cd backend && npm run dev &

# Frontend (if needed)
cd ../frontend && python3 -m http.server 8000 &

# Wait for startup
sleep 5
```

### Minute 20-25: Verify
```bash
# Health check
curl http://localhost:3000/api/health
curl http://localhost:3000/api/artifacts

# Check logs
tail backend-rollback.log | grep -i error

# Declare recovery
echo "✅ Services restored - monitoring"
```

---

## Automated Rollback (One Command)

```bash
# Fastest option - all 10 phases automated
./scripts/rollback.sh v<version> production

# Check progress
tail -f rollback-*.log
```

---

## Common Issues & Fixes

| Issue | Quick Fix |
|-------|-----------|
| "Git tag not found" | `git fetch origin --tags` then retry |
| "Port 3000 in use" | `lsof -ti:3000 \| xargs kill -9` |
| "Database corrupted" | Use older backup: `cp backups/db-backup-OLDER.sqlite backend/prisma/prod.sqlite` |
| "npm install fails" | `rm -rf node_modules && npm cache clean --force && npm install` |
| "Frontend won't build" | `cd frontend && npm run build -- --force` |

---

## Rollback Validation Checklist

```bash
# Verify each checkpoint
[ ] Code at correct version
      git describe --tags

[ ] Backend running
      curl http://localhost:3000/api/health
      
[ ] Frontend serving
      curl http://localhost:8000/index.html
      
[ ] Database accessible
      sqlite3 backend/prisma/prod.sqlite ".tables"
      
[ ] No error rate spike
      tail -50 backend.log | grep -c ERROR
      
[ ] API endpoints working
      curl http://localhost:3000/api/artifacts
```

---

## Communication Templates

### Incident Declared
```
🚨 INCIDENT ALERT
Product: AI Assessment System
Severity: CRITICAL
Time: <timestamp>
Action: Rolling back to version <version>
ETA: 20 minutes
Status: IN PROGRESS

Updates every 5 minutes below ⬇️
```

### Rollback Complete
```
✅ ROLLBACK SUCCESSFUL
Completed: <timestamp>
Duration: <minutes>
Version: Rolled back to <version>
Status: MONITORING
Next: Root cause analysis meeting

All systems operational ✓
```

---

## Monitoring After Rollback

Keep these running for 1 hour:

```bash
# Terminal 1: Application logs
tail -f backend-rollback.log

# Terminal 2: System metrics
watch -n 5 'ps aux | grep node; free -h; df -h'

# Terminal 3: API health
while true; do 
  curl -s http://localhost:3000/api/health
  sleep 10
done
```

---

## Escalation Contacts

| Role | Action | Time |
|------|--------|------|
| On-Call | Declare incident | < 2 min |
| Tech Lead | Approve rollback | < 5 min |
| DevOps | Execute rollback | < 30 min |
| Product Manager | Notify customers | After rollback |

---

## Post-Rollback (Do This After Recovery)

```bash
# 1. Create incident report
cat > INCIDENT_$(date +%Y%m%d_%H%M%S).md <<EOF
# Incident Report
- Time: <timestamp>
- Version: <failed-version>
- Root Cause: <to-be-determined>
- Impact: <duration and affected users>
- Resolution: Rolled back to <version>

## Timeline
- 10:15 - Issue detected
- 10:18 - Rollback started
- 10:35 - Recovery confirmed
- 10:45 - Monitoring stable

## Action Items
- [ ] Investigate root cause
- [ ] Fix issue in dev
- [ ] Test in staging
- [ ] Re-deploy with fix
EOF

# 2. Schedule post-mortem (within 24 hours)
# 3. Document lessons learned
# 4. Update rollback runbook if needed
```

---

## Key Files Reference

| File | Purpose |
|------|---------|
| `ROLLBACK_STRATEGY.md` | Full detailed procedure |
| `scripts/rollback.sh` | Automated rollback (recommended) |
| `scripts/backup.sh` | Pre-deployment backup |
| `backups/` | All backup files stored here |
| `rollback-*.log` | Detailed rollback logs |

---

## Critical Git Commands

```bash
# List tags (newest first)
git tag -l --sort=-version:refname

# Show specific tag info
git show v1.0.0

# Get commit hash of tag
git rev-parse v1.0.0

# Checkout tag
git checkout v1.0.0

# See what changed since tag
git log v1.0.0..HEAD --oneline
```

---

## Remember

✅ **Do This Before Every Deploy:**
- Run `./scripts/backup.sh`
- Tag the version
- Have team on standby

✅ **During Rollback:**
- Stay calm
- Follow the procedures
- Communicate status
- Don't skip validation steps

✅ **After Rollback:**
- Investigation (not blame)
- Document everything
- Update procedures
- Schedule post-mortem

---

**Need Help?**
- View detailed guide: `cat ROLLBACK_STRATEGY.md`
- Check logs: `tail -f rollback-*.log`
- Contact: @devops-team

---

**Last Tested:** [To be filled after drill]  
**Next Drill Scheduled:** [To be scheduled]
