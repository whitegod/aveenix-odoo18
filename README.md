# Odoo 18 Multi-Environment Pipeline

Complete production-ready deployment pipeline for Odoo 18 Community Edition with Replit, GitHub, CI/CD, rollbacks, and automated backups.

## 🚀 Quick Start

1. **Clone Repository**: `git clone https://github.com/whitegod/aveenix-odoo18.git`
2. **Install Dependencies**: `./scripts/setup/install_dependencies.sh`
3. **Configure Environments**: Edit `.env.sandbox`, `.env.integration`, `.env.staging`, `.env.live`
4. **Initialize Environments**: `./scripts/setup/init_environments.sh`
5. **Start Sandbox**: `./scripts/control/start_environment.sh sandbox`

## 📁 Project Structure

```
aveenix-odoo18/
├── .github/workflows/          # CI/CD automation
├── addons/                     # Custom Odoo modules
├── config/                     # Environment configurations
├── scripts/                    # Deployment, backup, rollback scripts
├── environments/               # Runtime data per environment
├── backups/                    # Backup storage
├── logs/                       # Application logs
└── docs/                       # Complete documentation
```

## 🌍 Environments

| Environment | Branch | Port | Purpose |
|------------|--------|------|---------|
| **Sandbox** | `sandbox` | 8069 | Development & testing |
| **Integration** | `integration` | 8070 | Feature integration |
| **Staging** | `staging` | 8071 | Pre-production testing |
| **Live** | `main` | 8072 | Production |

## 📖 Documentation

- [Complete Setup Guide](docs/01-SETUP-GUIDE.md)
- [Replit Usage](docs/02-REPLIT-GUIDE.md)
- [Deployment Pipeline](docs/03-DEPLOYMENT-GUIDE.md)
- [Rollback Procedures](docs/04-ROLLBACK-GUIDE.md)
- [Backup & Restore](docs/05-BACKUP-RESTORE-GUIDE.md)
- [Troubleshooting](docs/06-TROUBLESHOOTING.md)

## 🔄 Workflow

1. **Edit in Replit** → Push to `sandbox` branch
2. **Auto-deploy** to Sandbox environment
3. **Promote** through Integration → Staging → Live
4. **Rollback** if needed at any stage

## 🛠️ Key Features

✅ Four isolated environments with separate databases  
✅ Automated CI/CD with GitHub Actions  
✅ One-command rollbacks for any environment  
✅ Daily, weekly, and pre-deployment backups  
✅ Replit integration for seamless development  
✅ Health checks and automatic failure recovery  
✅ Complete audit trail and logging  

## 📞 Support

See [docs/06-TROUBLESHOOTING.md](docs/06-TROUBLESHOOTING.md) for common issues and solutions.

---

**Built for**: Aveenix Odoo 18 Deployment  
**Version**: 1.0.0  
**License**: MIT

