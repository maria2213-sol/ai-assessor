# Deployment Planning Template

**Deployment ID:** DEPLOY_[YYYYMMDD_HHMMSS]  
**Date:** [Deployment Date]  
**Time Window:** [Start Time] - [End Time] UTC  
**Environment:** [ ] Development [ ] Staging [ ] Production

---

## Pre-Deployment Planning

### 1. Scope of Changes
```
What's being deployed?
- Feature 1: [Description]
- Feature 2: [Description]
- Bug Fix: [Description]
- Infrastructure Change: [Description]

Files Changed:
- [File 1]
- [File 2]
- [File 3]
```

### 2. Risk Assessment

**Risk Level:** [ ] Low [ ] Medium [ ] High [ ] Critical

| Risk Factor | Assessment | Mitigation |
|---|---|---|
| Code Changes | [New/Modified/Complex] | [Strategy] |
| Database Changes | [Schema/Data/None] | [Strategy] |
| API Changes | [Breaking/Additive/None] | [Strategy] |
| Dependencies | [Updated/New/Removed] | [Strategy] |
| Third-party Services | [Changed/Same] | [Strategy] |

### 3. Testing Completed

- [ ] Unit tests passing (`npm test`)
- [ ] Integration tests passing
- [ ] Database migration tested
- [ ] API endpoints tested with Postman
- [ ] Frontend builds without errors
- [ ] Backend starts successfully
- [ ] No console errors or warnings
- [ ] Accessibility tests passed
- [ ] Performance baselines met
- [ ] Security scan completed

### 4. Stakeholders & Approvals

| Role | Name | Approval | Date |
|---|---|---|---|
| Developer | ________ | [ ] | ________ |
| Tech Lead | ________ | [ ] | ________ |
| QA Lead | ________ | [ ] | ________ |
| DevOps | ________ | [ ] | ________ |
| Product Manager | ________ | [ ] | ________ |

### 5. Rollback Decision Matrix

**Decision:** [ ] Proceed [ ] Hold [ ] Rollback

Trigger for immediate rollback:
- [ ] Application won't start
- [ ] Error rate > 5%
- [ ] Database connection fails
- [ ] API response time > 5 seconds
- [ ] Critical feature broken
- [ ] Data corruption detected
- [ ] Security vulnerability found

---

## Backup & Version Documentation

### Pre-Deployment Backup

```bash
# Run before deployment
./scripts/backup.sh production

# Backup completed: [Date/Time]
# Backup files location: /workspaces/ai-assessor/backups/
```

**Database Backup:**
- File: `db-backup-YYYY-MM-DD_HHMMSS.sqlite`
- Size: _______ MB
- Verified: [ ] Yes [ ] No

**Environment Backup:**
- File: `.env.backup.pre-deployment`
- Backed up: [ ] Yes [ ] No

**Git Tag:**
- Previous stable tag: `v_______`
- Current deploy tag: `v_______`
- Commit SHA: `_______`

---

## Deployment Checklist

### Phase 1: Pre-Deployment (30 minutes before)
- [ ] Notify team in Slack: "@channel Deploying version X.Y.Z in 30 minutes"
- [ ] Verify all approvals collected
- [ ] Run backup script
- [ ] Verify backups exist and are valid
- [ ] Confirm rollback procedures are ready
- [ ] Brief the team on deployment plan
- [ ] Check current system metrics (CPU, memory, disk)
- [ ] Verify database connections
- [ ] Test OpenAI API connectivity

### Phase 2: Deployment (Actual Deployment)
- [ ] Time: ________________
- [ ] Deployed by: ________________
- [ ] Code pushed: [ ] Yes [ ] No (Tag: ________)
- [ ] Backend restarted: [ ] Yes [ ] No
- [ ] Frontend rebuilt: [ ] Yes [ ] No
- [ ] Database migrations run: [ ] Yes [ ] No
- [ ] Services started: [ ] Yes [ ] No

### Phase 3: Initial Validation (5-10 minutes after)
- [ ] Backend health check passing
- [ ] Frontend loading without errors
- [ ] API endpoints responding
- [ ] Database accessible
- [ ] No error spikes in logs
- [ ] Critical APIs working

### Phase 4: Extended Validation (30 minutes after)
- [ ] All critical features functional
- [ ] Data integrity verified
- [ ] Performance metrics normal
- [ ] User-facing issues: [ ] None [ ] Minor [ ] Major
- [ ] Monitoring alerts configured

### Phase 5: Post-Deployment (1+ hours after)
- [ ] Declare deployment successful/unsuccessful
- [ ] Update status page if needed
- [ ] Document any issues encountered
- [ ] Schedule post-deployment review
- [ ] Gather team feedback

---

## Rollback Decision Log

**Timestamp:** ________________

**Issue Detected:** 
```
[Description of problem]
```

**Decision:** [ ] Continue Monitoring [ ] Rollback [ ] Hotfix

**Rationale:**
```
[Explanation of decision]
```

**Time to Decision:** ________ minutes

**Decided By:** ________________

---

## Communication Log

| Time | Message | Channel | Status |
|------|---------|---------|--------|
| __:__ | Deployment starting | Slack | Sent |
| __:__ | Deployment in progress | Slack | Sent |
| __:__ | Validation phase | Slack | Sent |
| __:__ | Deployment successful | Slack | Sent |

---

## Monitoring Dashboard Setup

**Metrics to Monitor (First 2 hours):**

```
1. Application Metrics:
   - Error rate (target: < 1%)
   - API latency p95 (target: < 2s)
   - Request throughput (baseline: _____ req/min)
   - Failed requests (target: 0)

2. System Metrics:
   - CPU usage (target: < 60%)
   - Memory usage (target: < 80%)
   - Disk space (target: > 20% free)
   - Database connections (target: < max pool)

3. Business Metrics:
   - Artifacts created (baseline: _____)
   - Scores generated (baseline: _____)
   - User sessions (baseline: _____)
```

---

## Rollback Procedures

### Automated Rollback
```bash
./scripts/rollback.sh v<previous-version> production
```

**Estimated Time:** 20-30 minutes

### Manual Rollback (if automated fails)
1. Revert code: `git checkout v<previous-version>`
2. Restore database: `cp backups/db-backup-*.sqlite backend/prisma/prod.sqlite`
3. Restart services: `systemctl restart ai-assessor`
4. Validate: `curl http://localhost:3000/api/health`

**Estimated Time:** 30-45 minutes

---

## Post-Deployment Review

**Scheduled for:** Date: ________ Time: ________ UTC

**Review Agenda:**
1. Deployment summary (2 min)
2. Issues encountered (5 min)
3. Performance impact (5 min)
4. Lessons learned (5 min)
5. Action items (5 min)

**Attendees:**
- [ ] Tech Lead
- [ ] Developer(s)
- [ ] DevOps
- [ ] Product Manager
- [ ] QA Lead

**Notes:**
```
[Space for meeting notes]
```

**Action Items:**
- [ ] Item 1: __________________ (Owner: ______, Due: ______)
- [ ] Item 2: __________________ (Owner: ______, Due: ______)
- [ ] Item 3: __________________ (Owner: ______, Due: ______)

---

## Sign-Off

| Role | Name | Signature | Date/Time |
|---|---|---|---|
| Deployment Lead | ________ | ________ | ________ |
| Tech Lead | ________ | ________ | ________ |
| DevOps | ________ | ________ | ________ |

---

## Appendix: Useful Commands

```bash
# Check deployment status
git describe --tags
git log -1 --pretty="%H %ai %B"

# View current environment
cat .env | grep -E "NODE_ENV|DATABASE_URL"

# Check service logs
tail -100 backend.log | grep -i error

# Monitor system resources
top -b -n 1 | head -20
free -h
df -h

# Database status
sqlite3 backend/prisma/prod.sqlite ".tables"
sqlite3 backend/prisma/prod.sqlite "SELECT COUNT(*) FROM artifacts;"

# API health check
curl http://localhost:3000/api/health | jq .

# Rollback (if needed)
./scripts/rollback.sh v<version> production
```

---

**Document Created:** November 14, 2025  
**Template Version:** 1.0  
**Next Review:** After first production deployment
