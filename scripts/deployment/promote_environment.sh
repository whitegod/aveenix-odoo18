#!/bin/bash
###############################################################################
# Promote Environment Script
# Promotes code from one environment to the next in the pipeline
# Usage: ./promote_environment.sh <source_environment>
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
if [ $# -ne 1 ]; then
    echo -e "${RED}Usage: $0 <source_environment>${NC}"
    echo -e "Valid source environments: sandbox | integration | staging"
    exit 1
fi

SOURCE_ENV=$1

# Determine source and target
case $SOURCE_ENV in
    sandbox)
        SOURCE_BRANCH="sandbox"
        TARGET_ENV="integration"
        TARGET_BRANCH="integration"
        ;;
    integration)
        SOURCE_BRANCH="integration"
        TARGET_ENV="staging"
        TARGET_BRANCH="staging"
        ;;
    staging)
        SOURCE_BRANCH="staging"
        TARGET_ENV="live"
        TARGET_BRANCH="main"
        ;;
    *)
        echo -e "${RED}Invalid source environment: $SOURCE_ENV${NC}"
        echo -e "Valid: sandbox | integration | staging"
        exit 1
        ;;
esac

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Environment Promotion${NC}"
echo -e "${BLUE}========================================${NC}\n"
echo -e "Source: ${YELLOW}$SOURCE_ENV${NC} ($SOURCE_BRANCH)"
echo -e "Target: ${YELLOW}$TARGET_ENV${NC} ($TARGET_BRANCH)\n"

cd /opt/odoo/custom-addons

# Show what will be promoted
echo -e "${BLUE}Changes to be promoted:${NC}"
git fetch origin "$SOURCE_BRANCH" "$TARGET_BRANCH"
git log --oneline "origin/$TARGET_BRANCH..origin/$SOURCE_BRANCH" | head -n 10
echo ""

read -p "Proceed with promotion? (yes/no): " -r
echo
if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
    echo -e "${YELLOW}Promotion cancelled${NC}"
    exit 0
fi

# Merge source branch into target branch
echo -e "${YELLOW}Merging $SOURCE_BRANCH into $TARGET_BRANCH...${NC}"
git checkout "$TARGET_BRANCH"
git pull origin "$TARGET_BRANCH"
git merge "origin/$SOURCE_BRANCH" --no-ff -m "Promote from $SOURCE_ENV to $TARGET_ENV"

# Push changes
echo -e "${YELLOW}Pushing changes to remote...${NC}"
git push origin "$TARGET_BRANCH"
echo -e "${GREEN}✓ Changes pushed${NC}\n"

# Deploy to target environment
echo -e "${YELLOW}Deploying to $TARGET_ENV...${NC}"
"$SCRIPT_DIR/deploy_environment.sh" "$TARGET_ENV" "$TARGET_BRANCH"

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}Promotion completed successfully!${NC}"
echo -e "${GREEN}========================================${NC}\n"
echo -e "${GREEN}$SOURCE_ENV → $TARGET_ENV${NC}\n"

