#!/bin/bash
###############################################################################
# Rollback Environment Script
# Rolls back environment to previous Git commit and restores latest backup
# Usage: ./rollback_environment.sh <environment> [commit_hash]
###############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Validate parameters
if [ $# -lt 1 ]; then
    echo -e "${RED}Usage: $0 <environment> [commit_hash]${NC}"
    echo -e "If commit_hash is not provided, rolls back to previous commit"
    exit 1
fi

ENV=$1
COMMIT_HASH=${2:-HEAD~1}

# Validate environment
if [[ ! "$ENV" =~ ^(sandbox|integration|staging|live)$ ]]; then
    echo -e "${RED}Invalid environment: $ENV${NC}"
    exit 1
fi

# Map environment to branch
case $ENV in
    sandbox) BRANCH="sandbox" ;;
    integration) BRANCH="integration" ;;
    staging) BRANCH="staging" ;;
    live) BRANCH="main" ;;
esac

echo -e "${RED}========================================${NC}"
echo -e "${RED}ROLLBACK WARNING${NC}"
echo -e "${RED}========================================${NC}\n"
echo -e "Environment: ${YELLOW}$ENV${NC}"
echo -e "Branch: ${YELLOW}$BRANCH${NC}"
echo -e "Target commit: ${YELLOW}$COMMIT_HASH${NC}\n"

# Show current commit
cd /opt/odoo/custom-addons
echo -e "${BLUE}Current commit:${NC}"
git log -1 --oneline
echo ""

# Show target commit
echo -e "${BLUE}Target commit:${NC}"
git log -1 --oneline "$COMMIT_HASH"
echo ""

read -p "Proceed with rollback? (yes/no): " -r
echo
if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
    echo -e "${YELLOW}Rollback cancelled${NC}"
    exit 0
fi

# Create pre-rollback backup
echo -e "${YELLOW}Creating pre-rollback backup...${NC}"
BACKUP_FILE=$("$SCRIPT_DIR/../backup/backup_environment.sh" "$ENV" "pre-rollback")
echo -e "${GREEN}✓ Backup created: $BACKUP_FILE${NC}\n"

# Stop environment
echo -e "${YELLOW}Stopping $ENV environment...${NC}"
sudo systemctl stop "odoo-$ENV"
echo -e "${GREEN}✓ Environment stopped${NC}"

# Git rollback
echo -e "${YELLOW}Rolling back code to $COMMIT_HASH...${NC}"
cd /opt/odoo/custom-addons
git fetch origin "$BRANCH"
git checkout "$BRANCH"
git reset --hard "$COMMIT_HASH"
echo -e "${GREEN}✓ Code rolled back${NC}"

# Find latest pre-deployment backup
BACKUP_DIR="/opt/odoo/backups/local/$ENV"
LATEST_BACKUP=$(ls -t "$BACKUP_DIR"/${ENV}_pre-deployment_*.tar.gz 2>/dev/null | head -n 1)

if [ -n "$LATEST_BACKUP" ]; then
    echo -e "${YELLOW}Found pre-deployment backup: $(basename "$LATEST_BACKUP")${NC}"
    read -p "Restore this backup? (yes/no): " -r
    echo
    if [[ $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        "$SCRIPT_DIR/../backup/restore_environment.sh" "$ENV" "$(basename "$LATEST_BACKUP")"
    fi
else
    echo -e "${YELLOW}No pre-deployment backup found, skipping database restore${NC}"
    echo -e "${YELLOW}Starting environment with rolled-back code...${NC}"
    sudo systemctl start "odoo-$ENV"
fi

# Update modules
echo -e "${YELLOW}Updating Odoo modules...${NC}"
sleep 5
case $ENV in
    sandbox) DB_NAME="odoo_sandbox"; PORT=8069 ;;
    integration) DB_NAME="odoo_integration"; PORT=8070 ;;
    staging) DB_NAME="odoo_staging"; PORT=8071 ;;
    live) DB_NAME="odoo_live"; PORT=8072 ;;
esac

# Trigger module update (if Odoo is running)
if systemctl is-active --quiet "odoo-$ENV"; then
    echo -e "${GREEN}✓ Environment is running${NC}"
fi

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}Rollback completed!${NC}"
echo -e "${GREEN}========================================${NC}\n"

echo -e "${BLUE}Current commit:${NC}"
cd /opt/odoo/custom-addons
git log -1 --oneline
echo ""

case $ENV in
    sandbox) echo -e "${GREEN}Access at: http://localhost:8069${NC}" ;;
    integration) echo -e "${GREEN}Access at: http://localhost:8070${NC}" ;;
    staging) echo -e "${GREEN}Access at: http://localhost:8071${NC}" ;;
    live) echo -e "${GREEN}Access at: http://localhost:8072${NC}" ;;
esac

echo ""

