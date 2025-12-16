#!/bin/bash
###############################################################################
# Environment Initialization Script
# Creates databases and configures all four environments
###############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Initializing Odoo Environments${NC}"
echo -e "${GREEN}========================================${NC}\n"

# Check if running as odoo user
if [ "$USER" != "odoo" ] && [ "$USER" != "root" ]; then
    echo -e "${RED}Please run as odoo user or root${NC}"
    exit 1
fi

# Function to create database
create_database() {
    local db_name=$1
    local env_name=$2
    
    echo -e "${YELLOW}Creating database: $db_name${NC}"
    
    if sudo -u postgres psql -lqt | cut -d \| -f 1 | grep -qw "$db_name"; then
        echo -e "${YELLOW}Database $db_name already exists, skipping...${NC}"
    else
        sudo -u postgres createdb -O odoo "$db_name"
        echo -e "${GREEN}Database $db_name created${NC}"
    fi
}

# Function to initialize environment directories
init_env_dirs() {
    local env=$1
    
    echo -e "${YELLOW}Initializing $env directories...${NC}"
    
    mkdir -p "/opt/odoo/data/$env"
    mkdir -p "/opt/odoo/logs/$env"
    mkdir -p "/opt/odoo/filestore/$env"
    mkdir -p "/opt/odoo/backups/local/$env"
    
    chown -R odoo:odoo "/opt/odoo/data/$env"
    chown -R odoo:odoo "/opt/odoo/logs/$env"
    chown -R odoo:odoo "/opt/odoo/filestore/$env"
    chown -R odoo:odoo "/opt/odoo/backups/local/$env"
    
    echo -e "${GREEN}$env directories initialized${NC}"
}

# Create databases for all environments
create_database "odoo_sandbox" "sandbox"
create_database "odoo_integration" "integration"
create_database "odoo_staging" "staging"
create_database "odoo_live" "live"

# Initialize directory structure for all environments
init_env_dirs "sandbox"
init_env_dirs "integration"
init_env_dirs "staging"
init_env_dirs "live"

# Copy configuration files
echo -e "${YELLOW}Copying configuration files...${NC}"
if [ -d "$PROJECT_ROOT/config" ]; then
    cp "$PROJECT_ROOT/config/odoo.conf.sandbox" /opt/odoo/data/sandbox/odoo.conf
    cp "$PROJECT_ROOT/config/odoo.conf.integration" /opt/odoo/data/integration/odoo.conf
    cp "$PROJECT_ROOT/config/odoo.conf.staging" /opt/odoo/data/staging/odoo.conf
    cp "$PROJECT_ROOT/config/odoo.conf.live" /opt/odoo/data/live/odoo.conf
    
    chown odoo:odoo /opt/odoo/data/*/odoo.conf
    echo -e "${GREEN}Configuration files copied${NC}"
fi

# Create systemd service files
echo -e "${YELLOW}Creating systemd service files...${NC}"

for env in sandbox integration staging live; do
    cat > "/etc/systemd/system/odoo-$env.service" <<EOF
[Unit]
Description=Odoo 18 - $env Environment
Documentation=https://www.odoo.com
After=network.target postgresql.service

[Service]
Type=simple
User=odoo
Group=odoo
ExecStart=/usr/bin/python3 /opt/odoo/odoo/odoo-bin -c /opt/odoo/data/$env/odoo.conf
WorkingDirectory=/opt/odoo/odoo
StandardOutput=journal+console
Restart=on-failure
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF
done

# Reload systemd
systemctl daemon-reload

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}Environment initialization complete!${NC}"
echo -e "${GREEN}========================================${NC}\n"

echo -e "${YELLOW}Available services:${NC}"
echo -e "  - odoo-sandbox    (Port 8069)"
echo -e "  - odoo-integration (Port 8070)"
echo -e "  - odoo-staging     (Port 8071)"
echo -e "  - odoo-live        (Port 8072)\n"

echo -e "${YELLOW}To start an environment:${NC}"
echo -e "  sudo systemctl start odoo-sandbox\n"

echo -e "${YELLOW}To enable auto-start on boot:${NC}"
echo -e "  sudo systemctl enable odoo-sandbox\n"

