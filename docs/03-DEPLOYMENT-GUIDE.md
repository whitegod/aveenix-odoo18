# Deployment Pipeline Guide

## Overview

This guide explains how the deployment pipeline works and how to promote code through the four environments.

## Environment Pipeline

```
Sandbox → Integration → Staging → Live (Production)
```

Each environment serves a specific purpose:

| Environment | Purpose | Branch | Port | Auto-Deploy |
|-------------|---------|--------|------|-------------|
| **Sandbox** | Development & initial testing | `sandbox` | 8069 | Yes |
| **Integration** | Feature integration & testing | `integration` | 8070 | Yes |
| **Staging** | Pre-production testing | `staging` | 8071 | Yes |
| **Live** | Production | `main` | 8072 | Yes |

## Deployment Methods

### Method 1: Automatic Deployment (Recommended)

Code is automatically deployed when you push to a branch:

```bash
# Push to sandbox - auto-deploys to Sandbox
git push origin sandbox

# Push to integration - auto-deploys to Integration
git push origin integration

# Push to staging - auto-deploys to Staging
git push origin staging

# Push to main - auto-deploys to Live
git push origin main
```

### Method 2: Manual Deployment

Deploy directly from the server:

```bash
# SSH into server
ssh user@your-server.com

# Deploy specific environment
cd /opt/odoo/aveenix-odoo18
sudo ./scripts/deployment/deploy_environment.sh <environment>
```

Examples:
```bash
sudo ./scripts/deployment/deploy_environment.sh sandbox
sudo ./scripts/deployment/deploy_environment.sh integration
sudo ./scripts/deployment/deploy_environment.sh staging
sudo ./scripts/deployment/deploy_environment.sh live
```

### Method 3: Environment Promotion (Recommended for Pipeline)

Promote code from one environment to the next:

```bash
# Promote Sandbox → Integration
sudo ./scripts/deployment/promote_environment.sh sandbox

# Promote Integration → Staging
sudo ./scripts/deployment/promote_environment.sh integration

# Promote Staging → Live
sudo ./scripts/deployment/promote_environment.sh staging
```

## Deployment Workflow

### Standard Development Cycle

#### 1. Develop in Sandbox

```bash
# Make changes in Replit or locally
# Commit and push to sandbox branch
git add .
git commit -m "[ADD] feature: new feature description"
git push origin sandbox
```

**Result**: Automatically deploys to Sandbox environment

#### 2. Test in Sandbox

- Access: http://your-server:8069
- Test your changes thoroughly
- Verify functionality
- Check for errors in logs

#### 3. Promote to Integration

Once Sandbox testing is complete:

```bash
cd /opt/odoo/aveenix-odoo18
sudo ./scripts/deployment/promote_environment.sh sandbox
```

This will:
1. Show changes to be promoted
2. Ask for confirmation
3. Merge sandbox → integration branch
4. Push to GitHub
5. Auto-deploy to Integration environment

**Result**: Code is now in Integration environment

#### 4. Integration Testing

- Access: http://your-server:8070
- Test integration with other features
- Perform integration tests
- Verify multi-module compatibility

#### 5. Promote to Staging

After Integration testing passes:

```bash
sudo ./scripts/deployment/promote_environment.sh integration
```

**Result**: Code is now in Staging environment

#### 6. Staging Testing

- Access: http://your-server:8071
- Perform final pre-production testing
- User acceptance testing (UAT)
- Performance testing
- Security checks

#### 7. Promote to Live (Production)

After Staging approval:

```bash
sudo ./scripts/deployment/promote_environment.sh staging
```

**Result**: Code is now in Live/Production environment

#### 8. Production Verification

- Access: http://your-server:8072
- Monitor closely for first few hours
- Check error logs
- Verify critical functionality

## Deployment Process Details

### What Happens During Deployment?

1. **Pre-deployment Backup**
   - Database snapshot created
   - Filestore backed up
   - Configuration saved
   - Git commit recorded

2. **Health Check**
   - Current service status verified
   - Resources checked

3. **Service Stop**
   - Odoo service gracefully stopped
   - Connections drained

4. **Code Update**
   - Latest code pulled from GitHub
   - Changes logged

5. **Service Start**
   - Odoo service started
   - Initialization monitored

6. **Post-deployment Health Check**
   - Service availability verified
   - Response times checked
   - If fails → Automatic rollback

7. **Module Update** (Optional)
   - Odoo modules updated
   - Database migrations applied

8. **Logging**
   - Full deployment logged
   - Commit history recorded

### Deployment Safety Features

1. **Automatic Backups**: Every deployment creates a backup
2. **Health Checks**: Service health verified before and after
3. **Automatic Rollback**: If deployment fails, automatically rolls back
4. **Git Tagging**: Production deployments are tagged
5. **Audit Trail**: Complete logs of all deployments

## Monitoring Deployments

### Via GitHub Actions

1. Go to repository → Actions tab
2. View running workflows
3. Click workflow for detailed logs
4. Green checkmark = Success
5. Red X = Failed (automatic rollback triggered)

### Via Server Logs

```bash
# View deployment logs
tail -f /opt/odoo/logs/deployments/deploy_*.log

# View Odoo logs
sudo journalctl -u odoo-sandbox -f
sudo journalctl -u odoo-integration -f
sudo journalctl -u odoo-staging -f
sudo journalctl -u odoo-live -f
```

### Check Environment Status

```bash
cd /opt/odoo/aveenix-odoo18
./scripts/control/status_all.sh
```

## Deployment Best Practices

### 1. Test Thoroughly in Each Environment

Don't skip environments. Each serves a purpose:
- Sandbox: Basic functionality testing
- Integration: Cross-module testing
- Staging: Full UAT and performance testing
- Live: Production

### 2. Deploy During Low-Traffic Periods

For production deployments:
- Schedule during off-peak hours
- Notify users in advance
- Have rollback plan ready

### 3. Monitor After Deployment

After promoting to any environment:
- Watch logs for errors
- Check key functionality
- Monitor performance metrics
- Be ready to rollback

### 4. Use Small, Incremental Changes

- Deploy frequently with small changes
- Easier to identify issues
- Faster rollback if needed
- Reduced risk

### 5. Document Changes

In commit messages and deployment notes:
- What changed
- Why it changed
- What to test
- Any special considerations

### 6. Communicate

For production deployments:
- Notify team members
- Update documentation
- Log deployment in tracking system
- Report completion status

## Emergency Deployment

For critical hotfixes that need to bypass the pipeline:

### Option 1: Fast-track Through Pipeline (Recommended)

```bash
# Deploy to sandbox
git push origin sandbox
# Quick test
# Immediately promote
sudo ./scripts/deployment/promote_environment.sh sandbox
# Quick test in integration
sudo ./scripts/deployment/promote_environment.sh integration
# Quick test in staging
sudo ./scripts/deployment/promote_environment.sh staging
# Deploy to production
```

### Option 2: Direct to Production (Use with Extreme Caution)

```bash
# Create hotfix branch
git checkout -b hotfix/critical-fix main

# Make fix
# ...

# Test locally if possible

# Merge to main
git checkout main
git merge hotfix/critical-fix
git push origin main

# Monitors deployment via GitHub Actions
```

**Warning**: Only use for critical production issues.

## Troubleshooting Deployments

### Deployment Fails

1. Check GitHub Actions logs
2. Check server logs: `sudo journalctl -u odoo-<env> -n 100`
3. Check deployment log: `/opt/odoo/logs/deployments/`
4. System will automatically rollback
5. Fix issue and redeploy

### Deployment Succeeds But Issues Found

1. Use rollback procedure (see [Rollback Guide](04-ROLLBACK-GUIDE.md))
2. Fix issues in development
3. Re-test in Sandbox
4. Promote through pipeline again

### Merge Conflicts

```bash
# Resolve conflicts locally
cd /opt/odoo/custom-addons
git fetch --all
git checkout <target-branch>
git merge <source-branch>

# Resolve conflicts in files
# Then:
git add .
git commit -m "Resolve merge conflicts"
git push origin <target-branch>
```

## Deployment Checklist

Before promoting to production:

- [ ] All tests pass in Staging
- [ ] Performance is acceptable
- [ ] No critical bugs
- [ ] Documentation updated
- [ ] Team notified
- [ ] Backup verified
- [ ] Rollback plan ready
- [ ] Off-peak time scheduled
- [ ] Monitoring ready

## Next Steps

- [Rollback Guide](04-ROLLBACK-GUIDE.md) - How to rollback deployments
- [Backup & Restore](05-BACKUP-RESTORE-GUIDE.md) - Backup procedures

## Quick Reference

```bash
# Promote through pipeline
sudo ./scripts/deployment/promote_environment.sh sandbox      # → Integration
sudo ./scripts/deployment/promote_environment.sh integration  # → Staging
sudo ./scripts/deployment/promote_environment.sh staging      # → Live

# Manual deployment
sudo ./scripts/deployment/deploy_environment.sh <environment>

# Check status
./scripts/control/status_all.sh

# View logs
sudo journalctl -u odoo-<environment> -f
tail -f /opt/odoo/logs/deployments/deploy_*.log
```

