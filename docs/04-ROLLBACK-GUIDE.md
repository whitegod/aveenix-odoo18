# Rollback Guide

## Overview

This guide explains how to rollback deployments when issues are discovered in any environment.

## When to Rollback

Rollback immediately if you detect:
- Critical bugs affecting users
- Data corruption
- Security vulnerabilities
- Performance degradation
- Service unavailability
- Breaking changes

## Rollback Methods

### Method 1: Automated Rollback Script (Recommended)

The fastest and safest way to rollback:

```bash
sudo ./scripts/rollback/rollback_environment.sh <environment> [commit_hash]
```

Examples:
```bash
# Rollback to previous commit
sudo ./scripts/rollback/rollback_environment.sh sandbox

# Rollback to specific commit
sudo ./scripts/rollback/rollback_environment.sh live abc1234
```

### Method 2: Manual Rollback

For more control over the rollback process.

### Method 3: Restore from Backup

Use when code rollback alone isn't sufficient.

## Detailed Rollback Procedures

### Rollback Sandbox Environment

```bash
cd /opt/odoo/aveenix-odoo18
sudo ./scripts/rollback/rollback_environment.sh sandbox
```

**What happens:**
1. Shows current and target commits
2. Asks for confirmation
3. Creates pre-rollback backup
4. Stops Sandbox service
5. Resets code to previous commit
6. Offers to restore database from backup
7. Restarts service
8. Verifies service health

**Time**: ~3-5 minutes

### Rollback Integration Environment

```bash
sudo ./scripts/rollback/rollback_environment.sh integration
```

Same process as Sandbox, but for Integration environment.

### Rollback Staging Environment

```bash
sudo ./scripts/rollback/rollback_environment.sh staging
```

Same process, with additional considerations:
- May affect ongoing UAT testing
- Notify testers before rollback
- Document rollback reason

### Rollback Live (Production) Environment

⚠️ **CRITICAL**: Production rollback requires extra care.

```bash
sudo ./scripts/rollback/rollback_environment.sh live
```

**Additional steps:**
1. **Notify stakeholders immediately**
2. **Document the incident**
3. **Monitor closely after rollback**
4. **Investigate root cause**
5. **Plan corrective action**

**Time**: ~5-10 minutes

## Rollback Process Details

### Step-by-Step: What Happens

#### 1. Pre-Rollback Information

```
Environment: live
Branch: main
Target commit: abc1234

Current commit:
def5678 [ADD] feature: New feature

Target commit:
abc1234 [FIX] bug: Previous stable version

Proceed with rollback? (yes/no):
```

#### 2. Pre-Rollback Backup

```
Creating pre-rollback backup...
✓ Database backup complete
✓ Filestore backup complete
✓ Configuration backup complete
✓ Git commit info saved
✓ Backup created: live_pre-rollback_20240615_143022.tar.gz
```

#### 3. Service Stop

```
Stopping live environment...
✓ Environment stopped
```

#### 4. Code Rollback

```
Rolling back code to abc1234...
✓ Code rolled back
```

#### 5. Database Restore (Optional)

```
Found pre-deployment backup: live_pre-deployment_20240615_120000.tar.gz
Restore this backup? (yes/no):
```

If **yes**:
- Database restored from backup
- Filestore restored from backup
- Configuration optionally restored

If **no**:
- Only code is rolled back
- Database remains at current state

#### 6. Service Start

```
Starting live environment...
✓ Service started successfully
```

#### 7. Verification

```
Rollback completed!

Current commit:
abc1234 [FIX] bug: Previous stable version

Access at: http://localhost:8072
```

## Rollback to Specific Commit

### Find Commit Hash

View recent commits:

```bash
cd /opt/odoo/custom-addons
git log --oneline -20
```

Output:
```
def5678 [ADD] feature: New feature (current)
abc1234 [FIX] bug: Bug fix
xyz9876 [IMP] module: Improvement
...
```

### Rollback to Specific Commit

```bash
sudo ./scripts/rollback/rollback_environment.sh live abc1234
```

This rolls back to commit `abc1234`, skipping any commits after it.

## Manual Rollback Process

If automated script isn't available or you need manual control:

### 1. Stop the Environment

```bash
sudo systemctl stop odoo-<environment>
```

### 2. Create Manual Backup

```bash
sudo -u postgres pg_dump -Fc odoo_<environment> > \
  /opt/odoo/backups/local/<environment>/manual_$(date +%Y%m%d_%H%M%S).dump

tar -czf /opt/odoo/backups/local/<environment>/filestore_$(date +%Y%m%d_%H%M%S).tar.gz \
  /opt/odoo/filestore/<environment>
```

### 3. Rollback Code

```bash
cd /opt/odoo/custom-addons
git log --oneline -10  # Find target commit
git reset --hard <commit_hash>
```

### 4. Restore Database (if needed)

```bash
# Find latest backup
ls -lth /opt/odoo/backups/local/<environment>/

# Restore
sudo -u postgres psql -c \
  "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname='odoo_<environment>';"
sudo -u postgres dropdb odoo_<environment>
sudo -u postgres createdb -O odoo odoo_<environment>
sudo -u postgres pg_restore -d odoo_<environment> /path/to/backup.dump
```

### 5. Restore Filestore (if needed)

```bash
rm -rf /opt/odoo/filestore/<environment>/*
tar -xzf /path/to/filestore_backup.tar.gz -C /opt/odoo/filestore/<environment>/
chown -R odoo:odoo /opt/odoo/filestore/<environment>
```

### 6. Start Environment

```bash
sudo systemctl start odoo-<environment>
```

### 7. Verify

```bash
sudo systemctl status odoo-<environment>
sudo journalctl -u odoo-<environment> -f
```

## Rollback from Backup

Use this when you need to restore both code and data to a specific point.

### List Available Backups

```bash
ls -lth /opt/odoo/backups/local/<environment>/
```

Output:
```
-rw-r--r-- 1 odoo odoo 450M Jun 15 14:30 live_pre-rollback_20240615_143022.tar.gz
-rw-r--r-- 1 odoo odoo 445M Jun 15 12:00 live_pre-deployment_20240615_120000.tar.gz
-rw-r--r-- 1 odoo odoo 440M Jun 14 02:00 live_daily_20240614_020000.tar.gz
-rw-r--r-- 1 odoo odoo 435M Jun 13 02:00 live_daily_20240613_020000.tar.gz
```

### Restore from Backup

```bash
sudo ./scripts/backup/restore_environment.sh <environment> <backup_file>
```

Example:
```bash
sudo ./scripts/backup/restore_environment.sh live \
  live_pre-deployment_20240615_120000.tar.gz
```

**Warning**: This will overwrite the current environment!

See [Backup & Restore Guide](05-BACKUP-RESTORE-GUIDE.md) for details.

## Automatic Rollback on Deployment Failure

The deployment system automatically rolls back if:
- Service fails to start after deployment
- Health check fails
- Critical error detected

**What happens:**
1. Deployment script detects failure
2. Immediately resets code to previous commit
3. Restores from pre-deployment backup
4. Restarts service
5. Logs incident
6. Notifies team (if configured)

You don't need to do anything - it's automatic!

Check logs to see what went wrong:
```bash
tail -f /opt/odoo/logs/deployments/deploy_*.log
```

## Post-Rollback Actions

After rolling back, you should:

### 1. Verify System Health

```bash
# Check service status
./scripts/control/status_all.sh

# Check logs for errors
sudo journalctl -u odoo-<environment> -n 100 --no-pager

# Test critical functionality
# - Log in as user
# - Test key workflows
# - Verify data integrity
```

### 2. Investigate Root Cause

- Review deployment logs
- Check code changes that were rolled back
- Identify what went wrong
- Document findings

### 3. Notify Stakeholders

For production rollbacks:
- Send notification to team
- Update status page (if applicable)
- Document in incident report
- Provide ETA for fix

### 4. Fix the Issue

- Create fix in development
- Test thoroughly in Sandbox
- Promote through pipeline
- Document the fix

### 5. Document the Incident

Create incident report with:
- What happened
- When it happened
- What was affected
- How it was resolved
- Root cause analysis
- Prevention measures

## Rollback Best Practices

### 1. Test Rollback Procedures

Regularly test rollback in non-production:
```bash
# Test in Sandbox
sudo ./scripts/rollback/rollback_environment.sh sandbox
# Verify it works
# Roll forward again
```

### 2. Keep Recent Backups

Automated backup system maintains:
- 30 days of daily backups
- 12 weeks of weekly backups
- All pre-deployment backups (30 days)

Don't delete these manually!

### 3. Monitor After Rollback

Watch system closely for 24 hours after production rollback:
- Error rates
- Response times
- User reports
- Data consistency

### 4. Plan Rollback Before Deployment

Before any production deployment:
- Identify rollback commit
- Verify backup exists
- Know rollback procedure
- Have team ready if needed

### 5. Document Everything

Log all rollbacks:
- Timestamp
- Environment
- Reason
- Who performed it
- Outcome
- Follow-up actions

## Troubleshooting Rollbacks

### Rollback Script Fails

If automated rollback fails:
1. Use manual rollback procedure (see above)
2. Check script logs for errors
3. Verify Git repository state
4. Check filesystem permissions

### Service Won't Start After Rollback

```bash
# Check detailed logs
sudo journalctl -u odoo-<environment> -n 200 --no-pager

# Check configuration
cat /opt/odoo/data/<environment>/odoo.conf

# Check database connectivity
sudo -u postgres psql -d odoo_<environment> -c "SELECT 1"

# Try manual start
sudo -u odoo /opt/odoo/odoo/odoo-bin \
  -c /opt/odoo/data/<environment>/odoo.conf
```

### Database Restore Fails

```bash
# Check backup integrity
tar -tzf /path/to/backup.tar.gz

# Check PostgreSQL logs
sudo journalctl -u postgresql -n 100

# Check disk space
df -h

# Try restore with verbose output
sudo -u postgres pg_restore -v -d odoo_<environment> backup.dump
```

### Can't Find Backup

```bash
# Search for backups
find /opt/odoo/backups -name "*<environment>*.tar.gz" -ls

# Check backup schedule ran
sudo journalctl -n 1000 | grep backup

# If no backups exist, you may need to accept current state
# and roll code forward with fixes
```

## Emergency Rollback Checklist

For production emergencies:

- [ ] Issue confirmed and critical
- [ ] Stakeholders notified
- [ ] Backup verified to exist
- [ ] Rollback command ready
- [ ] Team standing by
- [ ] Execute rollback
- [ ] Verify service health
- [ ] Confirm issue resolved
- [ ] Monitor for 1 hour
- [ ] Update stakeholders
- [ ] Begin root cause analysis
- [ ] Plan corrective deployment

## Next Steps

- [Backup & Restore Guide](05-BACKUP-RESTORE-GUIDE.md)
- [Troubleshooting Guide](06-TROUBLESHOOTING.md)

## Quick Reference

```bash
# Automatic rollback (recommended)
sudo ./scripts/rollback/rollback_environment.sh <environment>

# Rollback to specific commit
sudo ./scripts/rollback/rollback_environment.sh <environment> <commit_hash>

# View commit history
cd /opt/odoo/custom-addons && git log --oneline -20

# Restore from backup
sudo ./scripts/backup/restore_environment.sh <environment> <backup_file>

# Check status after rollback
./scripts/control/status_all.sh

# View logs
sudo journalctl -u odoo-<environment> -f
```

