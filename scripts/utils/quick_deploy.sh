#!/bin/bash
###############################################################################
# Quick Deploy Script
# Fast deployment for development (Sandbox only)
###############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Quick Deploy to Sandbox${NC}"
echo -e "${GREEN}========================================${NC}\n"

cd /opt/odoo/custom-addons

# Check current branch
BRANCH=$(git branch --show-current)
if [ "$BRANCH" != "sandbox" ]; then
    echo -e "${YELLOW}Switching to sandbox branch...${NC}"
    git checkout sandbox
fi

# Pull latest
echo -e "${YELLOW}Pulling latest changes...${NC}"
git pull origin sandbox

# Restart sandbox
echo -e "${YELLOW}Restarting Sandbox...${NC}"
sudo systemctl restart odoo-sandbox

sleep 3

if systemctl is-active --quiet odoo-sandbox; then
    echo -e "\n${GREEN}✓ Sandbox deployed and running!${NC}"
    echo -e "${GREEN}Access at: http://localhost:8069${NC}\n"
else
    echo -e "\n${RED}✗ Sandbox failed to start${NC}"
    echo -e "${YELLOW}Check logs: sudo journalctl -u odoo-sandbox -n 50${NC}\n"
    exit 1
fi

