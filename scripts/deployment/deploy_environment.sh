#!/bin/bash
###############################################################################
# Deploy Environment Script
# Deploys code to specified environment with pre-deployment backup
# Usage: ./deploy_environment.sh <environment> [branch]
###############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="/opt/odoo/logs/deployments/deploy_$(date +%Y%m%d_%H%M%S).log"

mkdir -p "$(dirname "$LOG_FILE")"

# Logging function
log() {
    echo -e "$1" | tee -a "$LOG_FILE"
}

# Validate parameters
if [ $# -lt 1 ]; then
    log "${RED}Usage: $0 <environment> [branch]${NC}"
    exit 1
fi

ENV=$1

# Map environment to branch if not provided
if [ $# -eq 2 ]; then
    BRANCH=$2
else
    case $ENV in
        sandbox) BRANCH="sandbox" ;;
        integration) BRANCH="integration" ;;
        staging) BRANCH="staging" ;;
        live) BRANCH="main" ;;
        *)
            log "${RED}Invalid environment: $ENV${NC}"
            exit 1
            ;;
    esac
fi

# Validate environment
if [[ ! "$ENV" =~ ^(sandbox|integration|staging|live)$ ]]; then
    log "${RED}Invalid environment: $ENV${NC}"
    exit 1
fi

log "${BLUE}========================================${NC}"
log "${BLUE}Deploying to $ENV environment${NC}"
log "${BLUE}========================================${NC}\n"
log "Environment: ${YELLOW}$ENV${NC}"
log "Branch: ${YELLOW}$BRANCH${NC}"
log "Time: $(date)\n"

# Health check before deployment
log "${YELLOW}Running pre-deployment health check...${NC}"
if systemctl is-active --quiet "odoo-$ENV"; then
    log "${GREEN}✓ Service is running${NC}"
else
    log "${YELLOW}⚠ Service is not running${NC}"
fi

# Create pre-deployment backup
log "${YELLOW}Creating pre-deployment backup...${NC}"
BACKUP_FILE=$("$SCRIPT_DIR/../backup/backup_environment.sh" "$ENV" "pre-deployment" 2>&1 | tail -n 1)
log "${GREEN}✓ Backup created: $BACKUP_FILE${NC}\n"

# Stop environment
log "${YELLOW}Stopping $ENV environment...${NC}"
sudo systemctl stop "odoo-$ENV" 2>/dev/null || true
sleep 2
log "${GREEN}✓ Environment stopped${NC}"

# Pull latest code
log "${YELLOW}Pulling latest code from $BRANCH...${NC}"
cd /opt/odoo/custom-addons

# Store current commit for rollback
PREVIOUS_COMMIT=$(git rev-parse HEAD)
log "Previous commit: $PREVIOUS_COMMIT"

# Pull new code
git fetch origin "$BRANCH"
git checkout "$BRANCH"
git pull origin "$BRANCH"

NEW_COMMIT=$(git rev-parse HEAD)
log "New commit: $NEW_COMMIT"
log "${GREEN}✓ Code updated${NC}\n"

# Show changes
log "${BLUE}Changes in this deployment:${NC}"
git log --oneline "$PREVIOUS_COMMIT..$NEW_COMMIT" | head -n 10
log ""

# Start environment
log "${YELLOW}Starting $ENV environment...${NC}"
sudo systemctl start "odoo-$ENV"
sleep 5

# Health check after deployment
log "${YELLOW}Running post-deployment health check...${NC}"
RETRY_COUNT=0
MAX_RETRIES=12

while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    if systemctl is-active --quiet "odoo-$ENV"; then
        log "${GREEN}✓ Service started successfully${NC}"
        break
    fi
    RETRY_COUNT=$((RETRY_COUNT + 1))
    log "${YELLOW}Waiting for service to start... ($RETRY_COUNT/$MAX_RETRIES)${NC}"
    sleep 5
done

if [ $RETRY_COUNT -eq $MAX_RETRIES ]; then
    log "${RED}✗ Service failed to start!${NC}"
    log "${RED}Initiating automatic rollback...${NC}\n"
    
    # Automatic rollback
    cd /opt/odoo/custom-addons
    git reset --hard "$PREVIOUS_COMMIT"
    
    log "${YELLOW}Restoring from backup...${NC}"
    "$SCRIPT_DIR/../backup/restore_environment.sh" "$ENV" "$BACKUP_FILE"
    
    log "${RED}Deployment failed and rolled back${NC}"
    exit 1
fi

# Update Odoo modules
log "${YELLOW}Updating Odoo modules...${NC}"
case $ENV in
    sandbox) DB_NAME="odoo_sandbox" ;;
    integration) DB_NAME="odoo_integration" ;;
    staging) DB_NAME="odoo_staging" ;;
    live) DB_NAME="odoo_live" ;;
esac

# Module update command (requires odoo-bin)
# Uncomment and customize as needed
# sudo -u odoo /opt/odoo/odoo/odoo-bin -c "/opt/odoo/data/$ENV/odoo.conf" -d "$DB_NAME" -u all --stop-after-init

log "${GREEN}✓ Deployment completed${NC}\n"

log "${BLUE}========================================${NC}"
log "${BLUE}Deployment Summary${NC}"
log "${BLUE}========================================${NC}"
log "Environment: $ENV"
log "Branch: $BRANCH"
log "Previous commit: $PREVIOUS_COMMIT"
log "New commit: $NEW_COMMIT"
log "Backup: $BACKUP_FILE"
log "Status: ${GREEN}SUCCESS${NC}"
log ""

# Display access information
case $ENV in
    sandbox) log "${GREEN}Access at: http://localhost:8069${NC}" ;;
    integration) log "${GREEN}Access at: http://localhost:8070${NC}" ;;
    staging) log "${GREEN}Access at: http://localhost:8071${NC}" ;;
    live) log "${GREEN}Access at: http://localhost:8072${NC}" ;;
esac

log "\n${YELLOW}Log file:${NC} $LOG_FILE\n"

