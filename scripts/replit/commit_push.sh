#!/bin/bash
###############################################################################
# Replit Commit and Push Script
# Helps developers commit and push changes from Replit
###############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Commit & Push to GitHub${NC}"
echo -e "${BLUE}========================================${NC}\n"

# Check if on sandbox branch
CURRENT_BRANCH=$(git branch --show-current)
if [ "$CURRENT_BRANCH" != "sandbox" ]; then
    echo -e "${YELLOW}Warning: You are on branch '$CURRENT_BRANCH'${NC}"
    echo -e "${YELLOW}Switching to 'sandbox' branch...${NC}"
    git checkout sandbox
fi

# Show current status
echo -e "${YELLOW}Current changes:${NC}"
git status --short
echo ""

# Check if there are changes
if [ -z "$(git status --porcelain)" ]; then
    echo -e "${GREEN}No changes to commit${NC}"
    exit 0
fi

# Get commit message
echo -e "${BLUE}Enter commit message:${NC}"
read -r COMMIT_MESSAGE

if [ -z "$COMMIT_MESSAGE" ]; then
    echo -e "${RED}Commit message cannot be empty${NC}"
    exit 1
fi

# Add all changes
echo -e "${YELLOW}Adding changes...${NC}"
git add .

# Commit
echo -e "${YELLOW}Committing...${NC}"
git commit -m "$COMMIT_MESSAGE"

# Push
echo -e "${YELLOW}Pushing to GitHub...${NC}"
git push origin sandbox

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}✓ Changes pushed successfully!${NC}"
echo -e "${GREEN}========================================${NC}\n"
echo -e "${YELLOW}Your changes will be automatically deployed to Sandbox environment.${NC}"
echo -e "${YELLOW}Check GitHub Actions for deployment status:${NC}"
echo -e "${BLUE}https://github.com/whitegod/aveenix-odoo18/actions${NC}\n"

