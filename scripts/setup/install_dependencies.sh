#!/bin/bash
###############################################################################
# Odoo 18 Dependencies Installation Script
# Installs all required system packages and Python dependencies for Odoo 18
###############################################################################

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Odoo 18 Dependencies Installation${NC}"
echo -e "${GREEN}========================================${NC}\n"

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Please run as root or with sudo${NC}"
    exit 1
fi

# Update system
echo -e "${YELLOW}Updating system packages...${NC}"
apt-get update
apt-get upgrade -y

# Install PostgreSQL
echo -e "${YELLOW}Installing PostgreSQL...${NC}"
apt-get install -y postgresql postgresql-contrib

# Install Python 3.10+
echo -e "${YELLOW}Installing Python 3...${NC}"
apt-get install -y python3 python3-pip python3-dev python3-venv

# Install system dependencies
echo -e "${YELLOW}Installing system dependencies...${NC}"
apt-get install -y \
    git \
    wget \
    curl \
    build-essential \
    libssl-dev \
    libffi-dev \
    libxml2-dev \
    libxslt1-dev \
    zlib1g-dev \
    libsasl2-dev \
    libldap2-dev \
    libjpeg-dev \
    libpq-dev \
    liblcms2-dev \
    libblas-dev \
    libatlas-base-dev \
    npm \
    node-less \
    xfonts-75dpi \
    xfonts-base \
    fontconfig

# Install wkhtmltopdf (for PDF reports)
echo -e "${YELLOW}Installing wkhtmltopdf...${NC}"
WKHTMLTOX_VERSION="0.12.6.1-2"
WKHTMLTOX_DEB="wkhtmltox_${WKHTMLTOX_VERSION}.jammy_amd64.deb"
wget -q "https://github.com/wkhtmltopdf/packaging/releases/download/${WKHTMLTOX_VERSION}/${WKHTMLTOX_DEB}" -O /tmp/${WKHTMLTOX_DEB}
apt-get install -y /tmp/${WKHTMLTOX_DEB}
rm /tmp/${WKHTMLTOX_DEB}

# Install Node.js dependencies
echo -e "${YELLOW}Installing Node.js dependencies...${NC}"
npm install -g rtlcss

# Create odoo user
echo -e "${YELLOW}Creating odoo system user...${NC}"
if ! id -u odoo > /dev/null 2>&1; then
    useradd -m -d /opt/odoo -U -r -s /bin/bash odoo
    echo -e "${GREEN}User 'odoo' created${NC}"
else
    echo -e "${YELLOW}User 'odoo' already exists${NC}"
fi

# Create PostgreSQL user
echo -e "${YELLOW}Creating PostgreSQL user...${NC}"
sudo -u postgres psql -tc "SELECT 1 FROM pg_user WHERE usename = 'odoo'" | grep -q 1 || \
    sudo -u postgres createuser -s odoo

# Install Python dependencies
echo -e "${YELLOW}Installing Python dependencies...${NC}"
pip3 install --upgrade pip
pip3 install \
    setuptools \
    wheel \
    babel \
    chardet \
    cryptography \
    decorator \
    docutils \
    ebaysdk \
    freezegun \
    geoip2 \
    gevent \
    greenlet \
    idna \
    jinja2 \
    libsass \
    lxml \
    markupsafe \
    num2words \
    ofxparse \
    passlib \
    pillow \
    polib \
    psutil \
    psycopg2-binary \
    pydot \
    pyopenssl \
    pypdf2 \
    pyserial \
    python-dateutil \
    python-ldap \
    python-stdnum \
    pytz \
    pyusb \
    qrcode \
    reportlab \
    requests \
    urllib3 \
    vobject \
    werkzeug \
    xlrd \
    xlsxwriter \
    xlwt \
    zeep

# Create directory structure
echo -e "${YELLOW}Creating directory structure...${NC}"
mkdir -p /opt/odoo/{addons,custom-addons,data,logs,backups,filestore}
mkdir -p /opt/odoo/data/{sandbox,integration,staging,live}
mkdir -p /opt/odoo/logs/{sandbox,integration,staging,live}
mkdir -p /opt/odoo/filestore/{sandbox,integration,staging,live}
mkdir -p /opt/odoo/backups/{local,remote}

# Set permissions
chown -R odoo:odoo /opt/odoo
chmod -R 755 /opt/odoo

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}Installation completed successfully!${NC}"
echo -e "${GREEN}========================================${NC}\n"
echo -e "${YELLOW}Next steps:${NC}"
echo -e "1. Clone Odoo 18: ${GREEN}git clone --depth 1 --branch 18.0 https://github.com/odoo/odoo.git /opt/odoo/odoo${NC}"
echo -e "2. Run environment initialization: ${GREEN}./scripts/setup/init_environments.sh${NC}\n"

