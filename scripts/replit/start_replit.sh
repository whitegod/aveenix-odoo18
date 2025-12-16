#!/bin/bash
###############################################################################
# Replit Startup Script
# Initializes development environment in Replit
###############################################################################

set -e

# Color codes
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Odoo 18 Development on Replit${NC}"
echo -e "${BLUE}========================================${NC}\n"

# Check if first run
if [ ! -f ".replit_initialized" ]; then
    echo -e "${YELLOW}First-time setup detected...${NC}"
    
    # Install Python dependencies
    if [ -f "requirements.txt" ]; then
        echo -e "${YELLOW}Installing Python dependencies...${NC}"
        pip install -r requirements.txt
    fi
    
    # Create necessary directories
    mkdir -p addons logs data filestore
    
    # Mark as initialized
    touch .replit_initialized
    
    echo -e "${GREEN}✓ Initialization complete${NC}\n"
fi

# Display helpful information
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Development Environment Ready${NC}"
echo -e "${GREEN}========================================${NC}\n"

echo -e "${YELLOW}Current Branch:${NC} $(git branch --show-current)"
echo -e "${YELLOW}Last Commit:${NC} $(git log -1 --oneline)\n"

echo -e "${BLUE}Quick Commands:${NC}"
echo -e "  ${GREEN}./scripts/replit/commit_push.sh${NC} - Commit and push changes"
echo -e "  ${GREEN}./scripts/replit/sync_sandbox.sh${NC} - Sync with sandbox branch"
echo -e "  ${GREEN}git status${NC} - Check file changes\n"

echo -e "${YELLOW}NOTE:${NC} Code changes pushed to 'sandbox' branch will auto-deploy to Sandbox environment.\n"

# Keep the session alive
echo -e "${GREEN}Ready for development!${NC}\n"
exec bash

