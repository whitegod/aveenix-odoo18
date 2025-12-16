#!/bin/bash
###############################################################################
# Start Environment Script
# Usage: ./start_environment.sh <environment>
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

echo -e "${GREEN}Starting Odoo 18 - $ENV environment...${NC}"

# Check if service is already running
if systemctl is-active --quiet "odoo-$ENV"; then
    echo -e "${YELLOW}$ENV is already running${NC}"
    systemctl status "odoo-$ENV" --no-pager
    exit 0
fi

# Start the service
sudo systemctl start "odoo-$ENV"

# Wait a moment
sleep 3

# Check status
if systemctl is-active --quiet "odoo-$ENV"; then
    echo -e "${GREEN}$ENV started successfully!${NC}"
    
    # Display port information
    case $ENV in
        sandbox)
            echo -e "${GREEN}Access at: http://localhost:8069${NC}"
            ;;
        integration)
            echo -e "${GREEN}Access at: http://localhost:8070${NC}"
            ;;
        staging)
            echo -e "${GREEN}Access at: http://localhost:8071${NC}"
            ;;
        live)
            echo -e "${GREEN}Access at: http://localhost:8072${NC}"
            ;;
    esac
    
    echo -e "\n${YELLOW}View logs:${NC} sudo journalctl -u odoo-$ENV -f"
else
    echo -e "${RED}Failed to start $ENV${NC}"
    systemctl status "odoo-$ENV" --no-pager
    exit 1
fi

