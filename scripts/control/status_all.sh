#!/bin/bash
###############################################################################
# Check Status of All Environments
###############################################################################

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Odoo 18 Environment Status${NC}"
echo -e "${BLUE}========================================${NC}\n"

check_service() {
    local env=$1
    local port=$2
    
    if systemctl is-active --quiet "odoo-$env"; then
        echo -e "${GREEN}✓ $env${NC} - Running on port $port"
    else
        echo -e "${RED}✗ $env${NC} - Stopped"
    fi
}

check_service "sandbox" "8069"
check_service "integration" "8070"
check_service "staging" "8071"
check_service "live" "8072"

echo -e "\n${BLUE}========================================${NC}"
echo -e "${BLUE}PostgreSQL Databases${NC}"
echo -e "${BLUE}========================================${NC}\n"

# Check databases
for db in odoo_sandbox odoo_integration odoo_staging odoo_live; do
    if sudo -u postgres psql -lqt | cut -d \| -f 1 | grep -qw "$db"; then
        size=$(sudo -u postgres psql -c "SELECT pg_size_pretty(pg_database_size('$db'));" -t | xargs)
        echo -e "${GREEN}✓ $db${NC} - Size: $size"
    else
        echo -e "${RED}✗ $db${NC} - Not found"
    fi
done

echo -e "\n${BLUE}========================================${NC}"
echo -e "${BLUE}Disk Usage${NC}"
echo -e "${BLUE}========================================${NC}\n"

df -h /opt/odoo | tail -n 1

echo ""

