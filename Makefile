# Odoo 18 Multi-Environment Pipeline Makefile
# Convenient shortcuts for common operations

.PHONY: help status start stop restart backup restore deploy promote rollback health logs

help:
	@echo "Odoo 18 Management Commands"
	@echo "============================"
	@echo ""
	@echo "Environment Control:"
	@echo "  make start ENV=sandbox        - Start environment"
	@echo "  make stop ENV=sandbox         - Stop environment"
	@echo "  make restart ENV=sandbox      - Restart environment"
	@echo "  make status                   - Show all environments status"
	@echo ""
	@echo "Deployment:"
	@echo "  make deploy ENV=sandbox       - Deploy to environment"
	@echo "  make promote ENV=sandbox      - Promote to next environment"
	@echo "  make quick-deploy             - Quick deploy to sandbox"
	@echo ""
	@echo "Backup & Restore:"
	@echo "  make backup ENV=sandbox       - Backup environment"
	@echo "  make backup-all               - Backup all environments"
	@echo "  make restore ENV=sandbox FILE=backup.tar.gz - Restore from backup"
	@echo ""
	@echo "Rollback:"
	@echo "  make rollback ENV=sandbox     - Rollback environment"
	@echo ""
	@echo "Maintenance:"
	@echo "  make health ENV=sandbox       - Health check"
	@echo "  make logs ENV=sandbox         - View logs"
	@echo "  make logs-follow ENV=sandbox  - Follow logs"
	@echo "  make db-vacuum ENV=sandbox    - Vacuum database"
	@echo "  make db-size ENV=sandbox      - Show database size"
	@echo ""
	@echo "Module Management:"
	@echo "  make module-install ENV=sandbox MODULE=my_module"
	@echo "  make module-update ENV=sandbox MODULE=my_module"

# Environment Control
start:
	@./scripts/control/start_environment.sh $(ENV)

stop:
	@./scripts/control/stop_environment.sh $(ENV)

restart:
	@./scripts/control/restart_environment.sh $(ENV)

status:
	@./scripts/control/status_all.sh

# Deployment
deploy:
	@sudo ./scripts/deployment/deploy_environment.sh $(ENV)

promote:
	@sudo ./scripts/deployment/promote_environment.sh $(ENV)

quick-deploy:
	@sudo ./scripts/utils/quick_deploy.sh

# Backup & Restore
backup:
	@sudo ./scripts/backup/backup_environment.sh $(ENV) manual

backup-all:
	@sudo ./scripts/backup/backup_scheduler.sh manual

restore:
	@sudo ./scripts/backup/restore_environment.sh $(ENV) $(FILE)

# Rollback
rollback:
	@sudo ./scripts/rollback/rollback_environment.sh $(ENV)

# Maintenance
health:
	@./scripts/utils/health_check.sh $(ENV)

logs:
	@./scripts/utils/log_viewer.sh $(ENV) -n 100

logs-follow:
	@./scripts/utils/log_viewer.sh $(ENV) -f

logs-errors:
	@./scripts/utils/log_viewer.sh $(ENV) -e

db-vacuum:
	@sudo ./scripts/utils/database_manager.sh vacuum $(ENV)

db-size:
	@./scripts/utils/database_manager.sh size $(ENV)

db-tables:
	@./scripts/utils/database_manager.sh tables $(ENV)

db-clean:
	@sudo ./scripts/utils/database_manager.sh clean $(ENV)

# Module Management
module-install:
	@sudo ./scripts/utils/module_manager.sh $(ENV) install $(MODULE)

module-update:
	@sudo ./scripts/utils/module_manager.sh $(ENV) update $(MODULE)

# Git shortcuts
git-status:
	@cd /opt/odoo/custom-addons && git status

git-log:
	@cd /opt/odoo/custom-addons && git log --oneline -10

git-diff:
	@cd /opt/odoo/custom-addons && git diff

