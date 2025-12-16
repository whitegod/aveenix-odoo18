# Complete Setup Guide

## Overview

This guide will walk you through setting up the complete Odoo 18 multi-environment pipeline from scratch.

## Prerequisites

- Ubuntu 20.04+ or Debian 11+ server
- Root or sudo access
- At least 4GB RAM (8GB recommended)
- 50GB+ disk space
- GitHub account
- Replit account (optional, for IDE integration)

## Installation Steps

### 1. Clone the Repository

```bash
cd /opt
sudo git clone https://github.com/whitegod/aveenix-odoo18.git
sudo chown -R $USER:$USER aveenix-odoo18
cd aveenix-odoo18
```

### 2. Install System Dependencies

```bash
sudo chmod +x scripts/setup/install_dependencies.sh
sudo ./scripts/setup/install_dependencies.sh
```

This script will:
- Install PostgreSQL
- Install Python 3.10+ and dependencies
- Install wkhtmltopdf for PDF generation
- Create `odoo` system user
- Create directory structure
- Install all required Python packages

**Expected time**: 10-15 minutes

### 3. Clone Odoo 18

```bash
sudo -u odoo git clone --depth 1 --branch 18.0 \
  https://github.com/odoo/odoo.git /opt/odoo/odoo
```

### 4. Configure Custom Addons Repository

```bash
sudo -u odoo git clone https://github.com/whitegod/aveenix-odoo18.git \
  /opt/odoo/custom-addons
cd /opt/odoo/custom-addons
```

### 5. Initialize Environments

```bash
sudo chmod +x scripts/setup/init_environments.sh
sudo ./scripts/setup/init_environments.sh
```

This creates:
- Four PostgreSQL databases (odoo_sandbox, odoo_integration, odoo_staging, odoo_live)
- Directory structures for each environment
- Systemd service files
- Configuration files

### 6. Configure Database Password

For each environment, update the database password in PostgreSQL:

```bash
sudo -u postgres psql
ALTER USER odoo WITH PASSWORD 'your_secure_password';
\q
```

Then update each config file:
```bash
sudo nano /opt/odoo/data/sandbox/odoo.conf
```

Change `db_password = False` to `db_password = your_secure_password`

Repeat for integration, staging, and live.

### 7. Configure Admin Password

Generate a secure admin password hash:

```bash
python3 -c "from passlib.context import CryptContext; \
  print(CryptContext(['pbkdf2_sha512']).hash('your_admin_password'))"
```

Update each `odoo.conf` file with the generated hash:
```
admin_passwd = $pbkdf2-sha512$600000$GENERATED_HASH
```

### 8. Start Environments

Start all environments:

```bash
sudo systemctl start odoo-sandbox
sudo systemctl start odoo-integration
sudo systemctl start odoo-staging
sudo systemctl start odoo-live
```

Enable auto-start on boot:

```bash
sudo systemctl enable odoo-sandbox
sudo systemctl enable odoo-integration
sudo systemctl enable odoo-staging
sudo systemctl enable odoo-live
```

### 9. Verify Installation

Check status:

```bash
./scripts/control/status_all.sh
```

Access environments:
- Sandbox: http://localhost:8069
- Integration: http://localhost:8070
- Staging: http://localhost:8071
- Live: http://localhost:8072

### 10. Initialize Odoo Database

For each environment, access the URL and:
1. Select "Create Database"
2. Master Password: Your configured admin password
3. Database Name: Use existing (odoo_sandbox, etc.)
4. Email: admin@example.com
5. Password: Your admin user password
6. Language: Select your language
7. Country: Select your country
8. Demo data: Unchecked (for production-like setup)

### 11. Configure GitHub Integration

#### a. Generate SSH Key for Server

```bash
ssh-keygen -t ed25519 -C "odoo-server@example.com" -f ~/.ssh/odoo_deploy
```

#### b. Add Public Key to GitHub

```bash
cat ~/.ssh/odoo_deploy.pub
```

Copy the output and add to GitHub:
- Go to your repository → Settings → Deploy keys
- Add deploy key (with write access)

#### c. Configure GitHub Secrets

In your repository → Settings → Secrets and variables → Actions:

Add these secrets:
- `SSH_PRIVATE_KEY`: Content of `~/.ssh/odoo_deploy`
- `SSH_USER`: Your server username
- `SERVER_HOST`: Your server IP or domain

### 12. Configure Automated Backups

Add to crontab:

```bash
sudo crontab -e
```

Add these lines:

```cron
# Daily backups at 2 AM
0 2 * * * /opt/odoo/aveenix-odoo18/scripts/backup/backup_scheduler.sh daily

# Weekly backups at 3 AM on Sundays
0 3 * * 0 /opt/odoo/aveenix-odoo18/scripts/backup/backup_scheduler.sh weekly
```

### 13. Configure Firewall (Optional but Recommended)

```bash
sudo ufw allow 22/tcp    # SSH
sudo ufw allow 80/tcp    # HTTP
sudo ufw allow 443/tcp   # HTTPS
sudo ufw allow 8069/tcp  # Sandbox
sudo ufw allow 8070/tcp  # Integration
sudo ufw allow 8071/tcp  # Staging
sudo ufw allow 8072/tcp  # Live
sudo ufw enable
```

### 14. Set Up Reverse Proxy (Optional but Recommended)

For production, use Nginx as reverse proxy:

```bash
sudo apt install nginx
```

Create configuration:

```bash
sudo nano /etc/nginx/sites-available/odoo
```

```nginx
upstream odoo-sandbox {
    server 127.0.0.1:8069;
}

server {
    listen 80;
    server_name sandbox.example.com;
    
    access_log /var/log/nginx/odoo-sandbox-access.log;
    error_log /var/log/nginx/odoo-sandbox-error.log;
    
    proxy_buffers 16 64k;
    proxy_buffer_size 128k;
    
    location / {
        proxy_pass http://odoo-sandbox;
        proxy_next_upstream error timeout invalid_header http_500 http_502 http_503;
        proxy_redirect off;
        
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
    
    location ~* /web/static/ {
        proxy_cache_valid 200 90m;
        proxy_buffering on;
        expires 864000;
        proxy_pass http://odoo-sandbox;
    }
}
```

Enable and restart:

```bash
sudo ln -s /etc/nginx/sites-available/odoo /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx
```

Repeat for other environments.

## Verification Checklist

- [ ] All four environments are running
- [ ] Databases are accessible
- [ ] Can log into each Odoo instance
- [ ] GitHub Actions workflows are configured
- [ ] Automated backups are scheduled
- [ ] All scripts are executable and working

## Next Steps

- [Replit Setup](02-REPLIT-GUIDE.md)
- [Deployment Guide](03-DEPLOYMENT-GUIDE.md)
- [Rollback Procedures](04-ROLLBACK-GUIDE.md)

## Troubleshooting

If you encounter issues, see [Troubleshooting Guide](06-TROUBLESHOOTING.md).

## Support

For issues or questions:
1. Check logs: `sudo journalctl -u odoo-sandbox -f`
2. Check environment status: `./scripts/control/status_all.sh`
3. Review troubleshooting guide

