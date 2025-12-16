#!/bin/bash
###############################################################################
# Module Manager Script
# Install, update, or uninstall Odoo modules
###############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

usage() {
    echo -e "${BLUE}Usage: $0 <environment> <action> <module_name>${NC}"
    echo -e "Actions: install | update | uninstall"
    echo -e "Example: $0 sandbox install my_custom_module"
    exit 1
}

if [ $# -ne 3 ]; then
    usage
fi

ENV=$1
ACTION=$2
MODULE=$3

# Validate environment
if [[ ! "$ENV" =~ ^(sandbox|integration|staging|live)$ ]]; then
    echo -e "${RED}Invalid environment: $ENV${NC}"
    exit 1
fi

# Validate action
if [[ ! "$ACTION" =~ ^(install|update|uninstall)$ ]]; then
    echo -e "${RED}Invalid action: $ACTION${NC}"
    usage
fi

# Map environment to database
case $ENV in
    sandbox) DB_NAME="odoo_sandbox" ;;
    integration) DB_NAME="odoo_integration" ;;
    staging) DB_NAME="odoo_staging" ;;
    live) DB_NAME="odoo_live" ;;
esac

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Module Manager${NC}"
echo -e "${BLUE}========================================${NC}\n"
echo -e "Environment: ${YELLOW}$ENV${NC}"
echo -e "Action: ${YELLOW}$ACTION${NC}"
echo -e "Module: ${YELLOW}$MODULE${NC}"
echo -e "Database: ${YELLOW}$DB_NAME${NC}\n"

# Confirmation for production
if [ "$ENV" = "live" ]; then
    echo -e "${RED}WARNING: You are about to modify PRODUCTION!${NC}"
    read -p "Are you sure? (yes/no): " -r
    if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        echo -e "${YELLOW}Operation cancelled${NC}"
        exit 0
    fi
fi

# Map action to odoo command
case $ACTION in
    install)
        ODOO_CMD="-i $MODULE"
        ;;
    update)
        ODOO_CMD="-u $MODULE"
        ;;
    uninstall)
        echo -e "${RED}Uninstall must be done from Odoo UI${NC}"
        echo -e "Go to Apps → Find module → Uninstall"
        exit 1
        ;;
esac

# Stop environment
echo -e "${YELLOW}Stopping $ENV...${NC}"
sudo systemctl stop "odoo-$ENV"
sleep 2

# Run odoo command
echo -e "${YELLOW}Running module operation...${NC}"
sudo -u odoo /opt/odoo/odoo/odoo-bin \
    -c "/opt/odoo/data/$ENV/odoo.conf" \
    -d "$DB_NAME" \
    $ODOO_CMD \
    --stop-after-init \
    --no-http

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Module operation completed${NC}"
else
    echo -e "${RED}✗ Module operation failed${NC}"
    sudo systemctl start "odoo-$ENV"
    exit 1
fi

# Start environment
echo -e "${YELLOW}Starting $ENV...${NC}"
sudo systemctl start "odoo-$ENV"
sleep 3

if systemctl is-active --quiet "odoo-$ENV"; then
    echo -e "${GREEN}✓ $ENV started successfully${NC}\n"
else
    echo -e "${RED}✗ Failed to start $ENV${NC}\n"
    exit 1
fi

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Module $ACTION completed!${NC}"
echo -e "${GREEN}========================================${NC}\n"

