# Deployment & Rollback Checklist Card

**Print this card and keep it handy during deployments!**

---

## 🚀 PRE-DEPLOYMENT (Do This BEFORE Deployment)

- [ ] **Create Backup** → `./scripts/backup.sh production`
- [ ] **Verify Backups** → `ls -lh backups/ | grep "$(date +%Y-%m-%d)"`
- [ ] **Tag Version** → `git tag -a v$(date +%Y%m%d_%H%M%S) -m "Pre-deploy"`
- [ ] **Test Locally** → `npm run dev` (no errors)
- [ ] **Get Approvals** → Tech lead sign-off
- [ ] **Brief Team** → Post in `#deployments` channel
- [ ] **Check Staging** → Deploy to staging first
- [ ] **Monitor Staging** → Run for 30+ minutes

---

## 📋 DEPLOYMENT CHECKLIST

| Phase | Task | Time | Status |
|-------|------|------|--------|
| 1 | Deploy code | 10 min | ☐ |
| 2 | Health checks | 5 min | ☐ |
| 3 | Smoke tests | 5 min | ☐ |
| 4 | Monitor logs | 10 min | ☐ |

---

## 🎯 DECISION: Is It Working?

### ✅ YES - All Good
- [ ] Log shows no errors
- [ ] API responding normally
- [ ] Database working
- [ ] Frontend loading
- [ ] Users happy
- [ ] → **Declare Success**
- [ ] → **Continue monitoring**

### ❌ NO - Something Wrong

**Is it CRITICAL?** (Users can't access app / Data corrupted)
- [ ] YES → **ROLLBACK IMMEDIATELY** (See below)
- [ ] NO → **Investigate** (5-30 min) or **Fix with hotfix**

---

## 🔄 EMERGENCY ROLLBACK

**STEP 1: Alert Team (1 minute)**
```
@channel INCIDENT: Rolling back to previous version
Time: [now]
Reason: [issue description]
ETA: 30 minutes
```

**STEP 2: Execute Rollback (20-30 minutes)**
```bash
./scripts/rollback.sh v<VERSION> production
# Example: ./scripts/rollback.sh v20251114_100000 production
```

**STEP 3: Validate (5 minutes)**
```bash
curl http://localhost:3000/api/health
curl http://localhost:3000/api/artifacts
tail -50 backend.log | grep ERROR
```

**STEP 4: Confirm (1 minute)**
```
✅ Rollback successful - Version [X] restored
All systems operational
```

---

## 📊 QUICK DIAGNOSTICS

```bash
# Is backend running?
ps aux | grep node

# Is it listening on port 3000?
lsof -i :3000

# Any errors in logs?
tail -50 backend.log | grep ERROR

# Database working?
sqlite3 backend/prisma/prod.sqlite "SELECT COUNT(*) FROM artifacts;"

# API responding?
curl http://localhost:3000/api/health
```

---

## 🆘 COMMON ISSUES

| Problem | Fix |
|---------|-----|
| "Port 3000 in use" | `pkill -f "node app.js"` |
| "npm install hangs" | `npm cache clean --force` |
| "Git checkout fails" | `git stash` then `git checkout v<version>` |
| "Backend won't start" | Check .env, check logs: `tail -50 backend.log` |
| "Database corrupted" | Use older backup: `cp backups/db-backup-*.sqlite backend/prisma/prod.sqlite` |

---

## 📞 NEED HELP?

**On-Call Contacts:**
- Tech Lead: [name/contact]
- DevOps: [name/contact]

**Slack Channels:**
- Critical Issues: `#incidents` (mention @channel)
- Regular Deploy: `#deployments`
- Tech Discussion: `#devops`

---

## 🕐 TIMELINE

| Time | Action | Notes |
|------|--------|-------|
| T-30 min | Pre-deploy checks | Use checklist above |
| T-0 | Deploy | Notify team |
| T+5 min | Initial checks | Health check + logs |
| T+30 min | Smoke tests | Test key features |
| T+60 min | Monitoring | Watch for issues |
| T+120 min | All clear | Declare success |

---

## 📋 ROLLBACK TIMES

| Phase | Time |
|-------|------|
| Decision | 2-5 min |
| Code revert | 3 min |
| Rebuild | 5-8 min |
| Database restore | 5-10 min |
| Services start | 3-5 min |
| Validation | 5-10 min |
| **Total** | **20-45 min** |

---

## ✅ VALIDATION CHECKLIST (After Deployment or Rollback)

```bash
# 1. Backend running?
[ ] ps aux | grep node → Should show running process

# 2. Port listening?
[ ] lsof -i :3000 → Should show node on port 3000

# 3. Health check?
[ ] curl http://localhost:3000/api/health → Should return 200

# 4. Database accessible?
[ ] sqlite3 backend/prisma/prod.sqlite ".tables" → Should list tables

# 5. API working?
[ ] curl http://localhost:3000/api/artifacts → Should return data

# 6. No errors?
[ ] tail -20 backend.log | grep ERROR → Should be empty

# 7. Performance OK?
[ ] curl -w "%{time_total}s\n" http://localhost:3000/api/health → < 1 sec
```

---

## 🔐 BACKUP VERIFICATION

```bash
# Before every deployment:

# 1. Is backup created?
[ ] ls -lh backups/ | grep "$(date +%Y-%m-%d)"

# 2. Is it valid?
[ ] sqlite3 backups/db-backup-*.sqlite "SELECT COUNT(*) FROM artifacts;"

# 3. Size reasonable?
[ ] du -h backups/db-backup-*.sqlite → Should be > 0

# 4. Can restore?
[ ] Can you restore? (Don't actually do it in production)
```

---

## 📝 DOCUMENT REFERENCES

| What | Where | Read Time |
|------|-------|-----------|
| Quick Commands | ROLLBACK_QUICK_REFERENCE.md | 5 min |
| Full Strategy | ROLLBACK_STRATEGY.md | 30 min |
| Troubleshooting | INCIDENT_RESPONSE_GUIDE.md | 20 min |
| Planning | DEPLOYMENT_PLANNING_TEMPLATE.md | 10 min |

---

## 🎓 TEAM KNOWLEDGE

**Have you:**
- [ ] Read ROLLBACK_QUICK_REFERENCE.md?
- [ ] Tested backup.sh script locally?
- [ ] Run rollback.sh in staging?
- [ ] Know your role (Dev/DevOps/PM)?
- [ ] Know escalation contacts?
- [ ] Know what triggers rollback?

---

## 🚨 CRITICAL CONTACTS (Post on wall!)

```
ON-CALL ENGINEER: _________________ Phone: _________

TECH LEAD: _________________ Phone: _________

DEVOPS LEAD: _________________ Phone: _________

PRODUCT MANAGER: _________________ Phone: _________
```

---

## ⚡ RAPID RESPONSE GUIDE

```
1. DETECT PROBLEM (1 min)
   ↓
2. ALERT TEAM (1 min)
   ↓
3. ASSESS SEVERITY (2 min)
   ↓
4. DECIDE: Fix vs Rollback (2 min)
   ↓
5. EXECUTE (20-45 min)
   ↓
6. VALIDATE (5 min)
   ↓
7. CONFIRM RECOVERY (1 min)
   ↓
TOTAL: 30-60 minutes
```

---

## 🎯 Remember

✅ **Stay Calm** - You have procedures to follow  
✅ **Follow Process** - Don't skip steps  
✅ **Communicate** - Update team every 5 minutes  
✅ **Verify** - Always check after each major step  
✅ **Document** - Write down what happened  
✅ **Learn** - Improve procedures after each incident

---

## 📍 Common Mistakes to Avoid

- ❌ Don't deploy without backup
- ❌ Don't skip health checks
- ❌ Don't ignore warnings in logs
- ❌ Don't forget to notify team
- ❌ Don't rush validation steps
- ❌ Don't deploy during business critical hours
- ❌ Don't forget to tag versions

---

**Last Updated:** November 14, 2025  
**Keep this card in your pocket during deployments!**
