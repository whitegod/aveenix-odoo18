#!/bin/bash
###############################################################################
# Log Viewer Script
# View and analyze logs for Odoo environments
###############################################################################

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

usage() {
    echo -e "${BLUE}Usage: $0 <environment> [options]${NC}"
    echo -e "Options:"
    echo -e "  -f, --follow    Follow log output"
    echo -e "  -e, --errors    Show only errors"
    echo -e "  -n NUM          Show last NUM lines (default: 50)"
    echo -e "Examples:"
    echo -e "  $0 sandbox -f"
    echo -e "  $0 live --errors"
    echo -e "  $0 staging -n 100"
    exit 1
}

if [ $# -lt 1 ]; then
    usage
fi

ENV=$1
shift

# Validate environment
if [[ ! "$ENV" =~ ^(sandbox|integration|staging|live)$ ]]; then
    echo -e "${RED}Invalid environment: $ENV${NC}"
    exit 1
fi

# Default options
FOLLOW=false
ERRORS_ONLY=false
NUM_LINES=50

# Parse options
while [ $# -gt 0 ]; do
    case $1 in
        -f|--follow)
            FOLLOW=true
            ;;
        -e|--errors)
            ERRORS_ONLY=true
            ;;
        -n)
            shift
            NUM_LINES=$1
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            usage
            ;;
    esac
    shift
done

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Log Viewer: $ENV${NC}"
echo -e "${BLUE}========================================${NC}\n"

if [ "$FOLLOW" = true ]; then
    echo -e "${YELLOW}Following logs (Ctrl+C to stop)...${NC}\n"
    if [ "$ERRORS_ONLY" = true ]; then
        sudo journalctl -u "odoo-$ENV" -f | grep -E "ERROR|CRITICAL|WARNING"
    else
        sudo journalctl -u "odoo-$ENV" -f
    fi
else
    if [ "$ERRORS_ONLY" = true ]; then
        echo -e "${YELLOW}Showing errors only (last $NUM_LINES):${NC}\n"
        sudo journalctl -u "odoo-$ENV" -n "$NUM_LINES" --no-pager | grep -E "ERROR|CRITICAL|WARNING"
    else
        echo -e "${YELLOW}Showing last $NUM_LINES lines:${NC}\n"
        sudo journalctl -u "odoo-$ENV" -n "$NUM_LINES" --no-pager
    fi
fi

