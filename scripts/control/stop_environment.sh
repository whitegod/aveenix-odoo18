#!/bin/bash
###############################################################################
# Stop Environment Script
# Usage: ./stop_environment.sh <environment>
###############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Validate environment parameter
if [ $# -ne 1 ]; then
    echo -e "${RED}Usage: $0 <environment>${NC}"
    echo -e "Environments: sandbox | integration | staging | live"
    exit 1
fi

ENV=$1

# Validate environment name
if [[ ! "$ENV" =~ ^(sandbox|integration|staging|live)$ ]]; then
    echo -e "${RED}Invalid environment: $ENV${NC}"
    echo -e "Valid environments: sandbox | integration | staging | live"
    exit 1
fi

echo -e "${YELLOW}Stopping Odoo 18 - $ENV environment...${NC}"

# Check if service is running
if ! systemctl is-active --quiet "odoo-$ENV"; then
    echo -e "${YELLOW}$ENV is not running${NC}"
    exit 0
fi

# Stop the service
sudo systemctl stop "odoo-$ENV"

# Wait a moment
sleep 2

# Check status
if ! systemctl is-active --quiet "odoo-$ENV"; then
    echo -e "${GREEN}$ENV stopped successfully!${NC}"
else
    echo -e "${RED}Failed to stop $ENV${NC}"
    systemctl status "odoo-$ENV" --no-pager
    exit 1
fi

