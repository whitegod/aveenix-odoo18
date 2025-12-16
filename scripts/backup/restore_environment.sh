#!/bin/bash
###############################################################################
# Restore Environment Script
# Restores database and filestore from backup
# Usage: ./restore_environment.sh <environment> <backup_file>
###############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Validate parameters
if [ $# -ne 2 ]; then
    echo -e "${RED}Usage: $0 <environment> <backup_file>${NC}"
    echo -e "Example: $0 sandbox sandbox_daily_20240101_120000.tar.gz"
    exit 1
fi

ENV=$1
BACKUP_FILE=$2
BACKUP_DIR="/opt/odoo/backups/local/$ENV"
RESTORE_DIR="/tmp/odoo_restore_$$"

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

# Check if backup file exists
if [ ! -f "$BACKUP_DIR/$BACKUP_FILE" ]; then
    echo -e "${RED}Backup file not found: $BACKUP_DIR/$BACKUP_FILE${NC}"
    echo -e "${YELLOW}Available backups:${NC}"
    ls -lh "$BACKUP_DIR"/*.tar.gz 2>/dev/null || echo "No backups found"
    exit 1
fi

echo -e "${RED}========================================${NC}"
echo -e "${RED}WARNING: This will overwrite $ENV!${NC}"
echo -e "${RED}========================================${NC}\n"
echo -e "Environment: ${YELLOW}$ENV${NC}"
echo -e "Database: ${YELLOW}$DB_NAME${NC}"
echo -e "Backup: ${YELLOW}$BACKUP_FILE${NC}\n"
read -p "Are you sure you want to continue? (yes/no): " -r
echo
if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
    echo -e "${YELLOW}Restore cancelled${NC}"
    exit 0
fi

# Stop environment
echo -e "${YELLOW}Stopping $ENV environment...${NC}"
sudo systemctl stop "odoo-$ENV" 2>/dev/null || true
echo -e "${GREEN}✓ Environment stopped${NC}"

# Extract backup
echo -e "${YELLOW}Extracting backup...${NC}"
mkdir -p "$RESTORE_DIR"
tar -xzf "$BACKUP_DIR/$BACKUP_FILE" -C "$RESTORE_DIR"
BACKUP_NAME=$(basename "$BACKUP_FILE" .tar.gz)
cd "$RESTORE_DIR/$BACKUP_NAME"
echo -e "${GREEN}✓ Backup extracted${NC}"

# Drop and recreate database
echo -e "${YELLOW}Restoring database...${NC}"
sudo -u postgres psql -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname='$DB_NAME';" 2>/dev/null || true
sudo -u postgres dropdb "$DB_NAME" 2>/dev/null || true
sudo -u postgres createdb -O odoo "$DB_NAME"
sudo -u postgres pg_restore -d "$DB_NAME" database.dump
echo -e "${GREEN}✓ Database restored${NC}"

# Restore filestore
if [ -f "filestore.tar.gz" ]; then
    echo -e "${YELLOW}Restoring filestore...${NC}"
    FILESTORE_PATH="/opt/odoo/filestore/$ENV"
    rm -rf "$FILESTORE_PATH"
    mkdir -p "$FILESTORE_PATH"
    tar -xzf filestore.tar.gz -C "$FILESTORE_PATH"
    chown -R odoo:odoo "$FILESTORE_PATH"
    echo -e "${GREEN}✓ Filestore restored${NC}"
fi

# Restore configuration (optional, commented out by default)
# echo -e "${YELLOW}Restoring configuration...${NC}"
# cp odoo.conf "/opt/odoo/data/$ENV/odoo.conf"
# chown odoo:odoo "/opt/odoo/data/$ENV/odoo.conf"
# echo -e "${GREEN}✓ Configuration restored${NC}"

# Display git commit info if available
if [ -f "git_commit.txt" ]; then
    echo -e "\n${YELLOW}Backup was created from commit:${NC}"
    cat git_info.txt
    echo ""
fi

# Cleanup
rm -rf "$RESTORE_DIR"

# Start environment
echo -e "${YELLOW}Starting $ENV environment...${NC}"
sudo systemctl start "odoo-$ENV"
sleep 3

if systemctl is-active --quiet "odoo-$ENV"; then
    echo -e "${GREEN}✓ Environment started${NC}"
else
    echo -e "${RED}✗ Failed to start environment${NC}"
    exit 1
fi

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}Restore completed successfully!${NC}"
echo -e "${GREEN}========================================${NC}\n"

# Display access information
case $ENV in
    sandbox) echo -e "${GREEN}Access at: http://localhost:8069${NC}" ;;
    integration) echo -e "${GREEN}Access at: http://localhost:8070${NC}" ;;
    staging) echo -e "${GREEN}Access at: http://localhost:8071${NC}" ;;
    live) echo -e "${GREEN}Access at: http://localhost:8072${NC}" ;;
esac

echo ""

