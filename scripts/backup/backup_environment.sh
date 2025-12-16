#!/bin/bash
###############################################################################
# Backup Environment Script
# Creates full backup of database and filestore for specified environment
# Usage: ./backup_environment.sh <environment> [backup_type]
###############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Validate parameters
if [ $# -lt 1 ]; then
    echo -e "${RED}Usage: $0 <environment> [backup_type]${NC}"
    echo -e "Environments: sandbox | integration | staging | live"
    echo -e "Backup types: daily | weekly | manual | pre-deployment (default: manual)"
    exit 1
fi

ENV=$1
BACKUP_TYPE=${2:-manual}
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="/opt/odoo/backups/local/$ENV"
BACKUP_NAME="${ENV}_${BACKUP_TYPE}_${TIMESTAMP}"

# Validate environment
if [[ ! "$ENV" =~ ^(sandbox|integration|staging|live)$ ]]; then
    echo -e "${RED}Invalid environment: $ENV${NC}"
    exit 1
fi

# Database name mapping
case $ENV in
    sandbox) DB_NAME="odoo_sandbox" ;;
    integration) DB_NAME="odoo_integration" ;;
    staging) DB_NAME="odoo_staging" ;;
    live) DB_NAME="odoo_live" ;;
esac

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Backing up $ENV environment${NC}"
echo -e "${GREEN}========================================${NC}\n"

# Create backup directory structure
mkdir -p "$BACKUP_DIR/$BACKUP_NAME"

# Backup database
echo -e "${YELLOW}Backing up database: $DB_NAME${NC}"
sudo -u postgres pg_dump -Fc "$DB_NAME" > "$BACKUP_DIR/$BACKUP_NAME/database.dump"
echo -e "${GREEN}✓ Database backup complete${NC}"

# Backup filestore
echo -e "${YELLOW}Backing up filestore...${NC}"
FILESTORE_PATH="/opt/odoo/filestore/$ENV"
if [ -d "$FILESTORE_PATH" ]; then
    tar -czf "$BACKUP_DIR/$BACKUP_NAME/filestore.tar.gz" -C "$FILESTORE_PATH" .
    echo -e "${GREEN}✓ Filestore backup complete${NC}"
else
    echo -e "${YELLOW}⚠ Filestore directory not found, skipping${NC}"
fi

# Backup configuration
echo -e "${YELLOW}Backing up configuration...${NC}"
cp "/opt/odoo/data/$ENV/odoo.conf" "$BACKUP_DIR/$BACKUP_NAME/odoo.conf"
echo -e "${GREEN}✓ Configuration backup complete${NC}"

# Get current git commit
if [ -d "/opt/odoo/custom-addons/.git" ]; then
    cd /opt/odoo/custom-addons
    git rev-parse HEAD > "$BACKUP_DIR/$BACKUP_NAME/git_commit.txt"
    git log -1 --pretty=format:"%H%n%an%n%ae%n%ai%n%s" > "$BACKUP_DIR/$BACKUP_NAME/git_info.txt"
    echo -e "${GREEN}✓ Git commit info saved${NC}"
fi

# Create backup manifest
cat > "$BACKUP_DIR/$BACKUP_NAME/manifest.json" <<EOF
{
  "environment": "$ENV",
  "backup_type": "$BACKUP_TYPE",
  "timestamp": "$TIMESTAMP",
  "database": "$DB_NAME",
  "created_at": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "hostname": "$(hostname)",
  "backup_size": "$(du -sh "$BACKUP_DIR/$BACKUP_NAME" | cut -f1)"
}
EOF

# Compress entire backup
echo -e "${YELLOW}Compressing backup...${NC}"
cd "$BACKUP_DIR"
tar -czf "${BACKUP_NAME}.tar.gz" "$BACKUP_NAME"
rm -rf "$BACKUP_NAME"

BACKUP_SIZE=$(du -h "${BACKUP_DIR}/${BACKUP_NAME}.tar.gz" | cut -f1)

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}Backup completed successfully!${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Location:${NC} ${BACKUP_DIR}/${BACKUP_NAME}.tar.gz"
echo -e "${GREEN}Size:${NC} $BACKUP_SIZE\n"

# Cleanup old backups (keep last 30 days for daily, 12 weeks for weekly)
echo -e "${YELLOW}Cleaning up old backups...${NC}"
case $BACKUP_TYPE in
    daily)
        find "$BACKUP_DIR" -name "${ENV}_daily_*.tar.gz" -mtime +30 -delete
        ;;
    weekly)
        find "$BACKUP_DIR" -name "${ENV}_weekly_*.tar.gz" -mtime +84 -delete
        ;;
    pre-deployment)
        find "$BACKUP_DIR" -name "${ENV}_pre-deployment_*.tar.gz" -mtime +30 -delete
        ;;
esac

echo -e "${GREEN}✓ Cleanup complete${NC}\n"

# Return backup filename for use in scripts
echo "${BACKUP_NAME}.tar.gz"

