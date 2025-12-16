# Backup & Restore Guide

## Overview

This guide covers the comprehensive backup and restore system for all Odoo environments.

## Backup Strategy

### Backup Types

| Type | Frequency | Retention | Purpose |
|------|-----------|-----------|---------|
| **Daily** | Every day at 2 AM | 30 days | Regular backups |
| **Weekly** | Sundays at 3 AM | 12 weeks | Long-term backups |
| **Pre-deployment** | Before each deployment | 30 days | Rollback safety |
| **Manual** | On-demand | Until deleted | Special purposes |

### What Gets Backed Up

Each backup includes:
1. **Database**: Full PostgreSQL dump
2. **Filestore**: All uploaded files and attachments
3. **Configuration**: Odoo configuration file
4. **Git Info**: Current commit hash and details
5. **Manifest**: Backup metadata (timestamp, size, etc.)

## Automated Backups

### Setup Automated Backups

Backups are configured during initial setup, but here's how to verify or reconfigure:

#### 1. Check Cron Jobs

```bash
sudo crontab -l
```

Should show:
```cron
# Daily backups at 2 AM
0 2 * * * /opt/odoo/aveenix-odoo18/scripts/backup/backup_scheduler.sh daily

# Weekly backups at 3 AM on Sundays
0 3 * * 0 /opt/odoo/aveenix-odoo18/scripts/backup/backup_scheduler.sh weekly
```

#### 2. Add or Edit Cron Jobs

```bash
sudo crontab -e
```

Add the lines above if missing.

#### 3. Verify Backup Scripts are Executable

```bash
chmod +x /opt/odoo/aveenix-odoo18/scripts/backup/*.sh
```

### Automated Backup via GitHub Actions

GitHub Actions also handles automated backups:

- **Schedule**: Daily at 2 AM, Weekly on Sundays at 3 AM
- **Manual trigger**: Via GitHub Actions UI

To manually trigger:
1. Go to repository → Actions
2. Select "Scheduled Backups" workflow
3. Click "Run workflow"
4. Choose backup type (daily/weekly/manual)

## Manual Backups

### Backup Single Environment

```bash
sudo ./scripts/backup/backup_environment.sh <environment> [backup_type]
```

Examples:
```bash
# Manual backup of Sandbox
sudo ./scripts/backup/backup_environment.sh sandbox manual

# Pre-deployment backup of Live
sudo ./scripts/backup/backup_environment.sh live pre-deployment
```

### Backup All Environments

```bash
sudo ./scripts/backup/backup_scheduler.sh manual
```

This backs up all four environments (Sandbox, Integration, Staging, Live).

### Backup Process

When you run a backup:

```
========================================
Backing up sandbox environment
========================================

Backing up database: odoo_sandbox
✓ Database backup complete

Backing up filestore...
✓ Filestore backup complete

Backing up configuration...
✓ Configuration backup complete

✓ Git commit info saved

Compressing backup...

========================================
Backup completed successfully!
========================================
Location: /opt/odoo/backups/local/sandbox/sandbox_manual_20240615_143022.tar.gz
Size: 450M
```

## Backup Storage

### Local Storage

Backups are stored locally at:
```
/opt/odoo/backups/local/
├── sandbox/
├── integration/
├── staging/
└── live/
```

### Remote Storage (Optional)

For production, configure remote backup storage:

#### Option 1: Remote Server via rsync

Edit backup script or add to cron:

```bash
# After local backup, sync to remote server
rsync -avz --delete \
  /opt/odoo/backups/local/ \
  user@backup-server.com:/backups/odoo/
```

#### Option 2: Cloud Storage (AWS S3)

Install AWS CLI:
```bash
sudo apt install awscli
aws configure
```

Sync to S3:
```bash
aws s3 sync /opt/odoo/backups/local/ s3://your-bucket/odoo-backups/
```

#### Option 3: Cloud Storage (Google Cloud)

Install gsutil:
```bash
curl https://sdk.cloud.google.com | bash
exec -l $SHELL
gcloud init
```

Sync to Google Cloud Storage:
```bash
gsutil -m rsync -r /opt/odoo/backups/local/ gs://your-bucket/odoo-backups/
```

## Listing Backups

### List Backups for Environment

```bash
ls -lth /opt/odoo/backups/local/<environment>/
```

Example output:
```
-rw-r--r-- 1 odoo odoo 450M Jun 15 14:30 sandbox_pre-rollback_20240615_143022.tar.gz
-rw-r--r-- 1 odoo odoo 445M Jun 15 12:00 sandbox_pre-deployment_20240615_120000.tar.gz
-rw-r--r-- 1 odoo odoo 440M Jun 14 02:00 sandbox_daily_20240614_020000.tar.gz
-rw-r--r-- 1 odoo odoo 435M Jun 13 02:00 sandbox_daily_20240613_020000.tar.gz
```

### List All Backups

```bash
find /opt/odoo/backups/local/ -name "*.tar.gz" -ls | sort -k 9
```

### Check Backup Sizes

```bash
du -sh /opt/odoo/backups/local/*/
```

Example output:
```
5.2G    /opt/odoo/backups/local/sandbox/
4.8G    /opt/odoo/backups/local/integration/
6.1G    /opt/odoo/backups/local/staging/
8.5G    /opt/odoo/backups/local/live/
```

## Restoring from Backup

### Restore Single Environment

```bash
sudo ./scripts/backup/restore_environment.sh <environment> <backup_file>
```

Example:
```bash
sudo ./scripts/backup/restore_environment.sh sandbox \
  sandbox_daily_20240614_020000.tar.gz
```

### Restore Process

The restore script will:

1. **Display Warning**
```
========================================
WARNING: This will overwrite sandbox!
========================================

Environment: sandbox
Database: odoo_sandbox
Backup: sandbox_daily_20240614_020000.tar.gz

Are you sure you want to continue? (yes/no):
```

2. **Stop Environment**
```
Stopping sandbox environment...
✓ Environment stopped
```

3. **Extract Backup**
```
Extracting backup...
✓ Backup extracted
```

4. **Restore Database**
```
Restoring database...
✓ Database restored
```

5. **Restore Filestore**
```
Restoring filestore...
✓ Filestore restored
```

6. **Start Environment**
```
Starting sandbox environment...
✓ Environment started
```

7. **Completion**
```
========================================
Restore completed successfully!
========================================

Access at: http://localhost:8069
```

## Advanced Backup Operations

### Inspect Backup Contents

```bash
# List contents without extracting
tar -tzf /path/to/backup.tar.gz

# Extract to temporary location
mkdir /tmp/backup_inspect
tar -xzf /path/to/backup.tar.gz -C /tmp/backup_inspect/
ls -la /tmp/backup_inspect/

# View manifest
cat /tmp/backup_inspect/*/manifest.json

# View git info
cat /tmp/backup_inspect/*/git_info.txt

# Cleanup
rm -rf /tmp/backup_inspect
```

### Extract Only Database

```bash
# Extract backup
tar -xzf backup.tar.gz

# Extract database only
cd backup_folder_name
pg_restore -d odoo_target database.dump
```

### Extract Only Filestore

```bash
# Extract backup
tar -xzf backup.tar.gz

# Extract filestore
cd backup_folder_name
tar -xzf filestore.tar.gz -C /opt/odoo/filestore/target/
chown -R odoo:odoo /opt/odoo/filestore/target/
```

### Copy Production to Staging

Useful for testing with real data:

```bash
# 1. Backup Live environment
sudo ./scripts/backup/backup_environment.sh live manual

# 2. Get the backup filename
BACKUP_FILE=$(ls -t /opt/odoo/backups/local/live/*.tar.gz | head -n 1)

# 3. Copy backup to staging location
cp "$BACKUP_FILE" /opt/odoo/backups/local/staging/

# 4. Restore to Staging
sudo ./scripts/backup/restore_environment.sh staging \
  $(basename "$BACKUP_FILE")
```

**Warning**: Be careful with production data! Consider:
- Anonymizing sensitive data
- Compliance requirements (GDPR, etc.)
- Database size differences

## Backup Verification

### Test Backup Integrity

```bash
# Test backup can be extracted
tar -tzf backup.tar.gz > /dev/null && echo "OK" || echo "CORRUPTED"

# Extract and verify database
mkdir /tmp/backup_test
tar -xzf backup.tar.gz -C /tmp/backup_test/
cd /tmp/backup_test/*

# Check database dump
pg_restore --list database.dump | head -n 20

# Check filestore archive
tar -tzf filestore.tar.gz | head -n 20

# Cleanup
cd / && rm -rf /tmp/backup_test
```

### Regular Backup Testing

**Best practice**: Monthly restore test

1. Pick oldest backup from each environment
2. Restore to test database
3. Verify data integrity
4. Document results
5. Delete test database

Example:
```bash
# Create test database
sudo -u postgres createdb odoo_restore_test

# Restore oldest backup to test DB
sudo ./scripts/backup/restore_environment.sh staging oldest_backup.tar.gz

# Verify
# Access and test key functionality

# Cleanup
sudo -u postgres dropdb odoo_restore_test
```

## Backup Monitoring

### Check Last Backup Time

```bash
# Find most recent backup per environment
for env in sandbox integration staging live; do
    LATEST=$(ls -t /opt/odoo/backups/local/$env/*.tar.gz 2>/dev/null | head -n 1)
    if [ -n "$LATEST" ]; then
        echo "$env: $(basename $LATEST)"
        ls -lh "$LATEST"
    else
        echo "$env: NO BACKUPS FOUND!"
    fi
    echo ""
done
```

### Monitor Backup Disk Space

```bash
# Check backup directory size
du -sh /opt/odoo/backups/

# Check disk space
df -h /opt/odoo

# Find large backups
find /opt/odoo/backups -name "*.tar.gz" -size +1G -ls
```

### Backup Logs

```bash
# View recent backup logs
tail -f /opt/odoo/logs/backups/backup_*.log

# Search for errors
grep -r "ERROR" /opt/odoo/logs/backups/

# List all backup log files
ls -lth /opt/odoo/logs/backups/
```

## Backup Retention & Cleanup

### Automatic Cleanup

Backup scripts automatically clean old backups:
- **Daily backups**: Kept for 30 days
- **Weekly backups**: Kept for 12 weeks (84 days)
- **Pre-deployment backups**: Kept for 30 days
- **Manual backups**: Never auto-deleted

### Manual Cleanup

```bash
# Remove backups older than 60 days
find /opt/odoo/backups/local/ -name "*.tar.gz" -mtime +60 -delete

# Remove backups larger than 2GB
find /opt/odoo/backups/local/ -name "*.tar.gz" -size +2G -delete

# Keep only last 10 backups per environment
for env in sandbox integration staging live; do
    cd /opt/odoo/backups/local/$env/
    ls -t *.tar.gz | tail -n +11 | xargs -r rm
done
```

**Warning**: Always verify you have recent backups before deleting old ones!

## Disaster Recovery

### Full System Restore

In case of complete system failure:

#### 1. Rebuild Server

- Provision new server
- Run installation script
- Initialize environments

#### 2. Restore Code

```bash
cd /opt/odoo/custom-addons
git clone https://github.com/whitegod/aveenix-odoo18.git .
git checkout main  # or appropriate branch
```

#### 3. Restore Backups

For each environment:
```bash
# Copy backup files to server
scp backups/*.tar.gz user@new-server:/opt/odoo/backups/local/<env>/

# Restore
sudo ./scripts/backup/restore_environment.sh <environment> <backup_file>
```

#### 4. Verify and Start

```bash
./scripts/control/status_all.sh
# Test each environment
```

## Best Practices

### 1. 3-2-1 Backup Rule

- **3** copies of data
- **2** different storage types
- **1** off-site copy

Implementation:
- Local backups (1st copy)
- Remote server backups (2nd copy, different storage)
- Cloud backups (3rd copy, off-site)

### 2. Test Restores Regularly

- Monthly restore tests
- Document results
- Time the restore process
- Verify data integrity

### 3. Monitor Backup Success

- Check backup logs daily
- Alert on backup failures
- Verify backup sizes are reasonable
- Ensure cleanup is working

### 4. Secure Backups

```bash
# Encrypt sensitive backups
gpg --symmetric --cipher-algo AES256 backup.tar.gz

# Decrypt when needed
gpg --decrypt backup.tar.gz.gpg > backup.tar.gz
```

### 5. Document Procedures

- Keep this guide updated
- Document any customizations
- Record test results
- Maintain contact list for emergencies

## Troubleshooting

### Backup Fails

**Check disk space**:
```bash
df -h /opt/odoo
```

**Check permissions**:
```bash
ls -ld /opt/odoo/backups/local/
ls -ld /opt/odoo/backups/local/*/
```

**Check PostgreSQL**:
```bash
sudo -u postgres pg_dump --version
sudo -u postgres psql -l
```

### Restore Fails

**Check backup integrity**:
```bash
tar -tzf backup.tar.gz > /dev/null
```

**Check disk space**:
```bash
df -h /opt/odoo
```

**Check PostgreSQL connection**:
```bash
sudo -u postgres psql -c "SELECT 1"
```

### Backup Too Large

**Analyze what's large**:
```bash
# Extract and check sizes
tar -xzf backup.tar.gz
du -sh backup_folder_name/*
```

**Optimize**:
- Clean up old session data in Odoo
- Remove old logs
- Clean temporary files
- Consider database VACUUM

## Quick Reference

```bash
# Manual backup
sudo ./scripts/backup/backup_environment.sh <environment> manual

# Backup all environments
sudo ./scripts/backup/backup_scheduler.sh manual

# Restore from backup
sudo ./scripts/backup/restore_environment.sh <environment> <backup_file>

# List backups
ls -lth /opt/odoo/backups/local/<environment>/

# Check backup integrity
tar -tzf backup.tar.gz > /dev/null && echo "OK"

# Monitor disk usage
du -sh /opt/odoo/backups/

# View backup logs
tail -f /opt/odoo/logs/backups/backup_*.log
```

## Next Steps

- [Rollback Guide](04-ROLLBACK-GUIDE.md) - Using backups for rollbacks
- [Troubleshooting](06-TROUBLESHOOTING.md) - Solving common issues

