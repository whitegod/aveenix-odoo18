#!/bin/bash
###############################################################################
# Database Manager Script
# Manage PostgreSQL databases for Odoo environments
###############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

usage() {
    echo -e "${BLUE}Usage: $0 <action> <environment>${NC}"
    echo -e "Actions:"
    echo -e "  vacuum    - Optimize database (recommended weekly)"
    echo -e "  size      - Show database size"
    echo -e "  tables    - List largest tables"
    echo -e "  duplicate - Duplicate database for testing"
    echo -e "  clean     - Clean old sessions and temp data"
    exit 1
}

if [ $# -lt 2 ]; then
    usage
fi

ACTION=$1
ENV=$2

# Validate environment
if [[ ! "$ENV" =~ ^(sandbox|integration|staging|live)$ ]]; then
    echo -e "${RED}Invalid environment: $ENV${NC}"
    exit 1
fi

# Map environment to database
case $ENV in
    sandbox) DB_NAME="odoo_sandbox" ;;
    integration) DB_NAME="odoo_integration" ;;
    staging) DB_NAME="odoo_staging" ;;
    live) DB_NAME="odoo_live" ;;
esac

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Database Manager${NC}"
echo -e "${BLUE}========================================${NC}\n"

case $ACTION in
    vacuum)
        echo -e "${YELLOW}Vacuuming database: $DB_NAME${NC}"
        sudo -u postgres psql -d "$DB_NAME" -c "VACUUM FULL ANALYZE;"
        echo -e "${GREEN}✓ Vacuum completed${NC}"
        
        # Show size reduction
        SIZE=$(sudo -u postgres psql -d "$DB_NAME" -t -c "SELECT pg_size_pretty(pg_database_size('$DB_NAME'));")
        echo -e "Database size: ${GREEN}$SIZE${NC}"
        ;;
        
    size)
        echo -e "${YELLOW}Database: $DB_NAME${NC}"
        SIZE=$(sudo -u postgres psql -d "$DB_NAME" -t -c "SELECT pg_size_pretty(pg_database_size('$DB_NAME'));")
        echo -e "Size: ${GREEN}$SIZE${NC}\n"
        
        echo -e "${YELLOW}All databases:${NC}"
        sudo -u postgres psql -c "SELECT datname, pg_size_pretty(pg_database_size(datname)) FROM pg_database WHERE datname LIKE 'odoo_%' ORDER BY pg_database_size(datname) DESC;"
        ;;
        
    tables)
        echo -e "${YELLOW}Largest tables in $DB_NAME:${NC}\n"
        sudo -u postgres psql -d "$DB_NAME" -c "
            SELECT 
                schemaname || '.' || tablename AS table,
                pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size
            FROM pg_tables 
            WHERE schemaname = 'public'
            ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC
            LIMIT 20;
        "
        ;;
        
    duplicate)
        echo -e "${YELLOW}Duplicating $DB_NAME to ${DB_NAME}_copy${NC}"
        
        # Check if copy already exists
        if sudo -u postgres psql -lqt | cut -d \| -f 1 | grep -qw "${DB_NAME}_copy"; then
            echo -e "${RED}Database ${DB_NAME}_copy already exists${NC}"
            read -p "Drop and recreate? (yes/no): " -r
            if [[ $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
                sudo -u postgres dropdb "${DB_NAME}_copy"
            else
                exit 0
            fi
        fi
        
        # Create copy
        sudo -u postgres createdb -O odoo -T "$DB_NAME" "${DB_NAME}_copy"
        echo -e "${GREEN}✓ Database duplicated to ${DB_NAME}_copy${NC}"
        ;;
        
    clean)
        echo -e "${YELLOW}Cleaning temporary data from $DB_NAME${NC}"
        
        # Stop environment first
        echo -e "${YELLOW}Stopping $ENV...${NC}"
        sudo systemctl stop "odoo-$ENV"
        sleep 2
        
        # Clean sessions
        SESSIONS=$(sudo -u postgres psql -d "$DB_NAME" -t -c "SELECT COUNT(*) FROM ir_session;")
        echo -e "Found $SESSIONS sessions"
        sudo -u postgres psql -d "$DB_NAME" -c "DELETE FROM ir_session;"
        echo -e "${GREEN}✓ Sessions cleaned${NC}"
        
        # Clean logs (if table exists)
        LOG_COUNT=$(sudo -u postgres psql -d "$DB_NAME" -t -c "SELECT COUNT(*) FROM ir_logging;" 2>/dev/null || echo "0")
        if [ "$LOG_COUNT" != "0" ]; then
            echo -e "Found $LOG_COUNT log entries"
            sudo -u postgres psql -d "$DB_NAME" -c "DELETE FROM ir_logging WHERE create_date < NOW() - INTERVAL '30 days';"
            echo -e "${GREEN}✓ Old logs cleaned${NC}"
        fi
        
        # Vacuum after cleaning
        echo -e "${YELLOW}Running VACUUM...${NC}"
        sudo -u postgres psql -d "$DB_NAME" -c "VACUUM ANALYZE;"
        echo -e "${GREEN}✓ VACUUM completed${NC}"
        
        # Start environment
        echo -e "${YELLOW}Starting $ENV...${NC}"
        sudo systemctl start "odoo-$ENV"
        sleep 3
        echo -e "${GREEN}✓ $ENV started${NC}"
        ;;
        
    *)
        echo -e "${RED}Invalid action: $ACTION${NC}"
        usage
        ;;
esac

echo ""

