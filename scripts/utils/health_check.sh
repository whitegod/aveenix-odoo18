#!/bin/bash
###############################################################################
# Health Check Script
# Performs comprehensive health check on specified environment
###############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

if [ $# -ne 1 ]; then
    echo -e "${RED}Usage: $0 <environment>${NC}"
    exit 1
fi

ENV=$1

# Validate environment
if [[ ! "$ENV" =~ ^(sandbox|integration|staging|live)$ ]]; then
    echo -e "${RED}Invalid environment: $ENV${NC}"
    exit 1
fi

# Map environment to port and database
case $ENV in
    sandbox) PORT=8069; DB_NAME="odoo_sandbox" ;;
    integration) PORT=8070; DB_NAME="odoo_integration" ;;
    staging) PORT=8071; DB_NAME="odoo_staging" ;;
    live) PORT=8072; DB_NAME="odoo_live" ;;
esac

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Health Check: $ENV${NC}"
echo -e "${BLUE}========================================${NC}\n"

HEALTH_SCORE=0
MAX_SCORE=6

# Check 1: Service Status
echo -e "${YELLOW}Checking service status...${NC}"
if systemctl is-active --quiet "odoo-$ENV"; then
    echo -e "${GREEN}✓ Service is running${NC}"
    HEALTH_SCORE=$((HEALTH_SCORE + 1))
else
    echo -e "${RED}✗ Service is not running${NC}"
fi

# Check 2: Process Check
echo -e "${YELLOW}Checking process...${NC}"
if pgrep -f "odoo-bin.*$ENV" > /dev/null; then
    PID=$(pgrep -f "odoo-bin.*$ENV")
    echo -e "${GREEN}✓ Process running (PID: $PID)${NC}"
    HEALTH_SCORE=$((HEALTH_SCORE + 1))
else
    echo -e "${RED}✗ No process found${NC}"
fi

# Check 3: HTTP Response
echo -e "${YELLOW}Checking HTTP response...${NC}"
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:$PORT/web/health 2>/dev/null || echo "000")
if [ "$HTTP_CODE" = "200" ] || [ "$HTTP_CODE" = "303" ]; then
    echo -e "${GREEN}✓ HTTP responding (Code: $HTTP_CODE)${NC}"
    HEALTH_SCORE=$((HEALTH_SCORE + 1))
else
    echo -e "${RED}✗ HTTP not responding (Code: $HTTP_CODE)${NC}"
fi

# Check 4: Database Connection
echo -e "${YELLOW}Checking database connection...${NC}"
if sudo -u postgres psql -lqt | cut -d \| -f 1 | grep -qw "$DB_NAME"; then
    echo -e "${GREEN}✓ Database exists${NC}"
    HEALTH_SCORE=$((HEALTH_SCORE + 1))
    
    # Check if can connect
    if sudo -u postgres psql -d "$DB_NAME" -c "SELECT 1" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Database accessible${NC}"
        HEALTH_SCORE=$((HEALTH_SCORE + 1))
    else
        echo -e "${RED}✗ Cannot connect to database${NC}"
    fi
else
    echo -e "${RED}✗ Database does not exist${NC}"
fi

# Check 5: Disk Space
echo -e "${YELLOW}Checking disk space...${NC}"
DISK_USAGE=$(df /opt/odoo | tail -1 | awk '{print $5}' | sed 's/%//')
if [ "$DISK_USAGE" -lt 80 ]; then
    echo -e "${GREEN}✓ Disk space OK (${DISK_USAGE}% used)${NC}"
    HEALTH_SCORE=$((HEALTH_SCORE + 1))
elif [ "$DISK_USAGE" -lt 90 ]; then
    echo -e "${YELLOW}⚠ Disk space warning (${DISK_USAGE}% used)${NC}"
else
    echo -e "${RED}✗ Disk space critical (${DISK_USAGE}% used)${NC}"
fi

# Summary
echo -e "\n${BLUE}========================================${NC}"
echo -e "${BLUE}Health Score: $HEALTH_SCORE/$MAX_SCORE${NC}"
echo -e "${BLUE}========================================${NC}\n"

if [ $HEALTH_SCORE -eq $MAX_SCORE ]; then
    echo -e "${GREEN}System is healthy!${NC}"
    exit 0
elif [ $HEALTH_SCORE -ge 4 ]; then
    echo -e "${YELLOW}System has minor issues${NC}"
    exit 1
else
    echo -e "${RED}System has critical issues${NC}"
    exit 2
fi

