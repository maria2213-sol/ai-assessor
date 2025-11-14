# AI Assessment System - Rollback & Deployment Documentation

**Created:** November 14, 2025  
**Version:** 1.0  
**Status:** Ready for Production

---

## 📋 Overview

This directory contains comprehensive documentation and automated tools for managing deployments and rollbacks of the **AI Assessment System**. These procedures ensure rapid recovery from deployment failures while maintaining data integrity.

---

## 📚 Documentation Files

### 1. **ROLLBACK_QUICK_REFERENCE.md** ⚡
**Use this for:** Emergency situations, quick lookups  
**Contents:**
- Emergency rollback commands (< 2 minutes to read)
- Decision trees for common scenarios
- Quick validation checklists
- Communication templates
- Common fixes and troubleshooting

**Best for:** First responders, on-call engineers

```bash
# Example: Emergency rollback
./scripts/rollback.sh v1.0.0 production
```

---

### 2. **ROLLBACK_STRATEGY.md** 📖
**Use this for:** Understanding the complete strategy, planning, pre-deployment  
**Contents:**
- Overview and principles
- Pre-deployment checklist
- Deployment strategy (staging, production, canary)
- Rollback triggers (critical issues)
- Step-by-step rollback procedures (10 phases)
- Environment-specific procedures
- Post-rollback validation
- Recovery time objectives (RTO)
- Automated rollback scripts

**Best for:** Release managers, DevOps engineers, new team members learning the process

**Key Phases:**
1. Initialization & Decision
2. Service Shutdown
3. Code Rollback
4. Dependencies
5. Frontend Build
6. Database Restoration
7. Environment Configuration
8. Service Startup
9. Validation & Health Checks
10. Summary & Completion

---

### 3. **INCIDENT_RESPONSE_GUIDE.md** 🚨
**Use this for:** During actual incidents, troubleshooting  
**Contents:**
- Complete incident response process (5 steps)
- Rollback troubleshooting (10 common issues with solutions)
- Monitoring & detection strategies
- Emergency contacts and escalation
- Decision matrix for when to rollback
- Diagnostic scripts
- Real-time monitoring scripts

**Best for:** Incident commanders, on-call engineers, DevOps team

**Common Issues Covered:**
- Automated rollback failures
- Git checkout problems
- NPM install hangs
- Database restore failures
- Backend won't start
- Frontend build failures
- Health check failures
- Database connection issues
- Incomplete rollbacks
- Version mismatches

---

### 4. **DEPLOYMENT_PLANNING_TEMPLATE.md** 📋
**Use this for:** Before every deployment  
**Contents:**
- Pre-deployment planning checklist
- Risk assessment matrix
- Testing verification checklist
- Stakeholder approvals
- Backup verification
- Deployment phases checklist
- Monitoring setup
- Post-deployment review template
- Rollback decision documentation

**Best for:** Release managers, product managers, deployment leads

---

## 🛠️ Automated Scripts

### `scripts/rollback.sh` - Automated Rollback (Recommended)

**Purpose:** Fully automated rollback that handles all 10 phases  
**Time:** 15-30 minutes for complete rollback  
**Risk:** Low (all steps verified, with detailed logging)

**Usage:**

```bash
# Rollback to previous version
./scripts/rollback.sh v1.0.0 production

# With force flag (skips uncommitted changes warning)
./scripts/rollback.sh v1.0.0 production --force
```

**What it does:**
1. ✓ Validates inputs and git tags
2. ✓ Stops current services
3. ✓ Reverts code to previous version
4. ✓ Reinstalls all dependencies
5. ✓ Rebuilds frontend
6. ✓ Restores database from backup
7. ✓ Restores environment configuration
8. ✓ Starts backend service
9. ✓ Runs health checks and validation
10. ✓ Generates detailed logs

**Output:**
```
✓ SUCCESS: All rollback procedures completed successfully
  Version Reverted To: v1.0.0
  Environment: production
  Log File: rollback-2025-11-14_10-30-45.log
```

---

### `scripts/backup.sh` - Pre-Deployment Backup (Required Before Deploy)

**Purpose:** Create comprehensive backups before deploying  
**Time:** 2-5 minutes  
**Frequency:** Run before every deployment

**Usage:**

```bash
# Backup before deployment
./scripts/backup.sh production

# Result: All files in backups/ directory with timestamp
```

**What it backs up:**
1. **Database** - SQLite database file
2. **Environment** - `.env` configuration
3. **Git metadata** - Commit info, git status, recent changes
4. **Database metrics** - Row counts, recent data
5. **Build artifacts** - Frontend dist, backend node_modules
6. **Manifest** - Summary of all backed-up files

**Output:**
```
✓ SUCCESS: All backups completed successfully!
  Database backed up (15 MB)
  Environment configuration backed up
  Git metadata backed up
  Database metrics backed up
  Frontend build backed up (2.3 MB)
```

---

## 🚀 Quick Start Guide

### For First-Time Setup

```bash
# 1. Make scripts executable (if not already)
chmod +x scripts/rollback.sh scripts/backup.sh

# 2. Create backups directory
mkdir -p backups

# 3. Test backup script in development
./scripts/backup.sh development

# 4. Verify backups created
ls -lh backups/
```

### Before Each Deployment

```bash
# 1. Create comprehensive backup
./scripts/backup.sh production

# 2. Tag the current version
git tag -a v$(date +%Y%m%d_%H%M%S) -m "Pre-deployment snapshot"

# 3. Verify backups
ls -lh backups/ | grep "$(date +%Y-%m-%d)"

# 4. Brief the team
# Message: "Deploying version X.Y.Z in 30 minutes. Backups ready."

# 5. Deploy and monitor
# Monitor logs for 1+ hour
tail -f backend-rollback.log
```

### If Issues Occur

```bash
# 1. Make immediate decision (follow decision matrix in QUICK_REFERENCE.md)

# 2. Execute rollback
./scripts/rollback.sh v<previous-version> production

# 3. Monitor rollback
tail -f rollback-*.log

# 4. Validate after completion
curl http://localhost:3000/api/health
curl http://localhost:3000/api/artifacts

# 5. Notify team of resolution
# Message: "✅ Rollback successful. Version X.Y.Z reverted. Investigating issue."
```

---

## 📊 Decision Matrix

### When to Rollback (Immediate Action)

| Situation | Action | Time |
|-----------|--------|------|
| Application won't start | ROLLBACK | < 5 min |
| All APIs returning 500 errors | ROLLBACK | < 5 min |
| Database connection failed | ROLLBACK | < 5 min |
| Authentication system broken | ROLLBACK | < 5 min |
| Data corruption detected | ROLLBACK | < 5 min |
| Security vulnerability found | ROLLBACK | < 5 min |

### When to Investigate First

| Situation | Action | Time |
|-----------|--------|------|
| Single feature not working | INVESTIGATE | 5-15 min |
| API response time degradation | INVESTIGATE | 15-30 min |
| Some users reporting issues | INVESTIGATE | 15-30 min |
| Minor UI rendering issue | INVESTIGATE | 30+ min |

---

## 🔍 Monitoring After Deployment

### Critical Metrics to Watch (First 2 hours)

```bash
# 1. Error Rate
tail -100 backend.log | grep -c ERROR
# Target: < 10 errors

# 2. API Response Time
curl -w "Response time: %{time_total}s\n" http://localhost:3000/api/health
# Target: < 1 second

# 3. Database Status
sqlite3 backend/prisma/prod.sqlite "SELECT COUNT(*) FROM artifacts;"
# Target: Should return positive number

# 4. System Resources
top -bn1 | head -20
# Target: CPU < 60%, Memory < 80%
```

### Monitoring Script

```bash
# Keep running in a terminal during and after deployment
watch -n 5 'echo "=== API Health ===" && \
  curl -s http://localhost:3000/api/health && \
  echo -e "\n=== Errors (last 20 lines) ===" && \
  tail -20 backend.log | grep ERROR || echo "No errors" && \
  echo -e "\n=== Resources ===" && \
  ps aux | grep node && \
  echo "=== Disk ===" && \
  df -h /'
```

---

## 🔐 Data Safety

### Database Protection

- ✅ Backup created before every deployment
- ✅ Database integrity verified after restore
- ✅ Backups kept for 10 generations
- ✅ Backup location: `/workspaces/ai-assessor/backups/`

### Code Protection

- ✅ Git tags created for each version
- ✅ All changes tracked in git
- ✅ Previous versions always accessible
- ✅ No code permanently lost

### Configuration Protection

- ✅ Environment variables backed up
- ✅ `.env` file backed up pre-deployment
- ✅ API keys version controlled (separately)

---

## 📞 Emergency Contacts

| Role | When to Contact | SLA |
|------|-----------------|-----|
| **Tech Lead** | Authorize rollback decision | 5 min |
| **DevOps** | Execute rollback | 10 min |
| **Product Manager** | Communicate to users | 30 min |

**Slack Channels:**
- `#incidents` - Critical issues (mention @channel)
- `#deployments` - Regular deployment notifications
- `#devops` - Infrastructure and deployment discussion

---

## 📋 Testing & Drills

### Quarterly Rollback Test

**Schedule:** First Monday of every quarter  
**Duration:** 30-45 minutes  
**Environment:** Staging (NOT production)

```bash
# Execute rollback in staging to practice
./scripts/rollback.sh v<previous-version> staging

# Document:
# - Each phase completion time
# - Any issues encountered
# - Validation results
# - Lessons learned

# Update procedures based on findings
```

### Test Checklist

- [ ] Script executes without errors
- [ ] All 10 phases complete successfully
- [ ] Services start up properly
- [ ] Health checks pass
- [ ] Database data is consistent
- [ ] RTO targets met
- [ ] Communication was clear
- [ ] Team felt prepared

---

## 📈 Metrics & Objectives

### Recovery Time Objective (RTO)

| Phase | Target | Maximum |
|-------|--------|---------|
| Decision | 2 min | 5 min |
| Code Revert | 3 min | 5 min |
| Dependencies | 3 min | 8 min |
| Database | 5 min | 15 min |
| Services Start | 3 min | 5 min |
| Validation | 5 min | 10 min |
| **Total** | **21 min** | **45 min** |

### Success Criteria

- ✅ Rollback completes within 45 minutes
- ✅ All services running after rollback
- ✅ Health checks passing
- ✅ Database integrity verified
- ✅ Zero data loss
- ✅ Team communication clear
- ✅ Root cause documented

---

## 🔄 Workflow Summary

### Pre-Deployment (1 day before)

```
1. Run backup script → 2-5 min
2. Tag current version → 1 min
3. Brief team → 5 min
4. Get approvals → varies
```

### Deployment (Actual deployment)

```
1. Deploy code → 10-20 min
2. Run health checks → 5 min
3. Monitor metrics → 10+ min
4. Declare success/failure → 5 min
```

### If Issues (Rollback)

```
1. Declare incident → 2 min
2. Gather diagnostics → 3 min
3. Make decision → 5 min
4. Execute rollback → 20-30 min
5. Validate → 5 min
6. Communicate → 2 min
Total: ~40 min to recovery
```

### Post-Deployment

```
1. Monitor for 1-2 hours
2. Document issues (if any)
3. Schedule post-mortem (if rollback)
4. Plan fixes
5. Update procedures
```

---

## 🎓 Team Training

### Required Reading (New Team Members)

1. **ROLLBACK_QUICK_REFERENCE.md** - 10 minutes
2. **ROLLBACK_STRATEGY.md** - 30 minutes
3. **INCIDENT_RESPONSE_GUIDE.md** - 20 minutes

### Hands-On Training

1. Run backup script in development - 5 min
2. Practice rollback in staging - 30 min
3. Observe production deployment - 1 hour
4. Review past incidents - 30 min

### Sign-Off

- [ ] Read all documentation
- [ ] Completed hands-on training
- [ ] Can execute rollback independently
- [ ] Understands escalation procedures
- [ ] Knows emergency contacts

---

## 📝 Documentation Maintenance

### Review Schedule

- **After each deployment:** Check for improvements
- **After each incident:** Update relevant procedures
- **Quarterly:** Full documentation review
- **Annually:** Complete overhaul

### Update Procedure

1. Identify what needs updating
2. Edit the relevant .md file
3. Test the updated procedure
4. Get review from tech lead
5. Commit to git with clear message
6. Update version number
7. Notify team of changes

---

## 🔗 Related Resources

### Within This Repository

- `/scripts/rollback.sh` - Automated rollback script
- `/scripts/backup.sh` - Pre-deployment backup
- `/backups/` - Backup storage directory
- `git tags` - Version history

### External Resources

- Git Documentation: `git --help`
- NPM Documentation: `npm --help`
- Prisma Docs: https://www.prisma.io/docs/
- Node.js Docs: https://nodejs.org/en/docs/

---

## ✅ Checklist: Are You Ready?

### Infrastructure Ready?
- [ ] Backup scripts tested
- [ ] Rollback scripts tested
- [ ] Backups directory exists
- [ ] Database backups verified

### Team Ready?
- [ ] All team members trained
- [ ] On-call rotation established
- [ ] Escalation contacts known
- [ ] Slack channels configured

### Processes Ready?
- [ ] Pre-deployment checklist created
- [ ] Decision matrix understood
- [ ] Communication templates ready
- [ ] Quarterly drills scheduled

### Documentation Ready?
- [ ] All .md files reviewed
- [ ] Scripts tested and working
- [ ] Procedures are current
- [ ] Next review date scheduled

---

## 📞 Support

**Questions or Issues?**
- Tech Lead: [contact info]
- DevOps Team: [contact info]
- Slack: `#devops` channel

**Found a bug in procedures?**
1. Document the issue
2. Test your solution
3. Create a pull request
4. Get review from tech lead
5. Update this documentation

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0 | 2025-11-14 | Initial release - Complete rollback strategy |

---

## License & Attribution

**Document Owner:** DevOps Team  
**Last Updated:** November 14, 2025  
**Next Review:** February 14, 2026

---

## 🎯 Summary

This rollback system provides:

✅ **Rapid Recovery** - Get back to stable version in 15-45 minutes  
✅ **Data Protection** - Automated backups preserve database and config  
✅ **Clear Procedures** - Step-by-step guides for every scenario  
✅ **Team Readiness** - Training and decision support  
✅ **Minimal Risk** - Tested scripts with comprehensive validation  

**You are now ready to deploy with confidence!**
