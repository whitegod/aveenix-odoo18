#!/bin/bash
###############################################################################
# Replit Sync Script
# Pulls latest changes from sandbox branch
###############################################################################

set -e

# Color codes
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Sync with Sandbox Branch${NC}"
echo -e "${BLUE}========================================${NC}\n"

# Check for uncommitted changes
if [ -n "$(git status --porcelain)" ]; then
    echo -e "${YELLOW}You have uncommitted changes:${NC}"
    git status --short
    echo ""
    read -p "Stash changes before pulling? (yes/no): " -r
    if [[ $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        git stash
        echo -e "${GREEN}✓ Changes stashed${NC}\n"
    else
        echo -e "${YELLOW}Sync cancelled${NC}"
        exit 0
    fi
fi

# Checkout and pull
echo -e "${YELLOW}Pulling latest changes from sandbox...${NC}"
git checkout sandbox
git pull origin sandbox

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}✓ Sync completed!${NC}"
echo -e "${GREEN}========================================${NC}\n"

# Offer to restore stash
if git stash list | grep -q "stash@"; then
    read -p "Restore stashed changes? (yes/no): " -r
    if [[ $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        git stash pop
        echo -e "${GREEN}✓ Changes restored${NC}\n"
    fi
fi

