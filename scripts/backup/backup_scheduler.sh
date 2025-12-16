#!/bin/bash
###############################################################################
# Backup Scheduler Script
# Run this script via cron for automated backups
# Add to crontab:
#   0 2 * * * /opt/odoo/scripts/backup/backup_scheduler.sh daily
#   0 3 * * 0 /opt/odoo/scripts/backup/backup_scheduler.sh weekly
###############################################################################

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_TYPE=${1:-daily}
LOG_FILE="/opt/odoo/logs/backups/backup_${BACKUP_TYPE}_$(date +%Y%m%d).log"

mkdir -p "$(dirname "$LOG_FILE")"

{
    echo "========================================="
    echo "Automated Backup - $(date)"
    echo "Type: $BACKUP_TYPE"
    echo "========================================="
    
    # Backup all environments
    for env in sandbox integration staging live; do
        echo ""
        echo "Backing up $env..."
        "$SCRIPT_DIR/backup_environment.sh" "$env" "$BACKUP_TYPE" || echo "ERROR: Failed to backup $env"
    done
    
    echo ""
    echo "========================================="
    echo "Backup cycle completed - $(date)"
    echo "========================================="
    
} | tee -a "$LOG_FILE"

# Cleanup old log files (keep last 90 days)
find "$(dirname "$LOG_FILE")" -name "backup_*.log" -mtime +90 -delete

