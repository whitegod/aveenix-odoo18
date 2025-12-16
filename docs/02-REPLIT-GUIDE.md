# Replit Development Guide

## Overview

Replit serves as your cloud-based IDE for developing Odoo modules. Changes you make in Replit are automatically synced to GitHub and deployed to the Sandbox environment.

## Initial Setup

### 1. Import Repository to Replit

1. Log in to [Replit](https://replit.com)
2. Click "Create Repl"
3. Select "Import from GitHub"
4. Enter repository URL: `https://github.com/whitegod/aveenix-odoo18`
5. Click "Import from GitHub"

### 2. Configure GitHub Authentication

1. In Replit, go to "Tools" → "Secrets"
2. Add these secrets:
   - Key: `GITHUB_TOKEN`
   - Value: Your GitHub Personal Access Token

To create a token:
- GitHub → Settings → Developer settings → Personal access tokens
- Generate new token (classic)
- Select scopes: `repo`, `workflow`
- Copy token and add to Replit secrets

### 3. First Run

Click "Run" button. The startup script will:
- Install dependencies
- Create necessary directories
- Set up the development environment

## Daily Workflow

### Starting Your Work Session

1. Open your Repl
2. Click "Run" to start the environment
3. Open the Shell tab

Check current branch:
```bash
git branch --show-current
```

Should show: `sandbox`

### Making Code Changes

#### 1. Edit Files

Navigate to your custom addons directory:
```
addons/
  └── your_custom_module/
      ├── __init__.py
      ├── __manifest__.py
      ├── models/
      ├── views/
      └── ...
```

Edit files using Replit's editor.

#### 2. Test Locally (Optional)

If your Repl has enough resources, you can test changes locally before pushing.

#### 3. Check Changed Files

```bash
git status
```

#### 4. Commit and Push

Use the provided helper script:

```bash
./scripts/replit/commit_push.sh
```

Or manually:

```bash
git add .
git commit -m "Description of your changes"
git push origin sandbox
```

### Automated Deployment

Once you push to the `sandbox` branch:

1. GitHub receives the commit
2. GitHub Actions workflow triggers automatically
3. Code is deployed to Sandbox environment
4. You can access it at your Sandbox URL

**Monitor deployment**:
- Go to GitHub repository
- Click "Actions" tab
- Watch the deployment progress

Typical deployment time: 2-5 minutes

## Development Best Practices

### 1. Module Structure

Create new Odoo modules in the `addons/` directory:

```bash
mkdir -p addons/my_custom_module
cd addons/my_custom_module
```

Basic module structure:
```
my_custom_module/
├── __init__.py
├── __manifest__.py
├── models/
│   ├── __init__.py
│   └── my_model.py
├── views/
│   └── my_views.xml
├── security/
│   └── ir.model.access.csv
├── data/
└── static/
    └── description/
        └── icon.png
```

### 2. Commit Message Conventions

Use clear, descriptive commit messages:

```
[ADD] module_name: Short description
[FIX] module_name: Bug fix description
[IMP] module_name: Improvement description
[REF] module_name: Refactoring description
[REM] module_name: Removal description
```

Examples:
```bash
git commit -m "[ADD] inventory_custom: Add custom inventory report"
git commit -m "[FIX] sales_custom: Fix discount calculation bug"
git commit -m "[IMP] crm_custom: Improve lead scoring algorithm"
```

### 3. Branching Workflow

**Always work on the `sandbox` branch**:

```bash
# Ensure you're on sandbox
git checkout sandbox

# Pull latest changes
git pull origin sandbox

# Make your changes
# ...

# Commit and push
git add .
git commit -m "[ADD] feature: description"
git push origin sandbox
```

### 4. Syncing with Sandbox

Pull latest changes from the remote sandbox branch:

```bash
./scripts/replit/sync_sandbox.sh
```

This will:
1. Check for uncommitted changes
2. Optionally stash them
3. Pull latest from sandbox
4. Optionally restore stashed changes

## Common Tasks

### Create a New Module

```bash
cd addons
mkdir my_new_module
cd my_new_module
```

Create `__manifest__.py`:

```python
{
    'name': 'My New Module',
    'version': '18.0.1.0.0',
    'category': 'Custom',
    'summary': 'Short description',
    'description': """
        Long description of your module.
    """,
    'author': 'Your Name',
    'website': 'https://example.com',
    'license': 'LGPL-3',
    'depends': ['base', 'web'],
    'data': [
        'security/ir.model.access.csv',
        'views/my_views.xml',
    ],
    'installable': True,
    'application': False,
    'auto_install': False,
}
```

Create `__init__.py`:

```python
from . import models
```

### Edit Existing Module

1. Navigate to module directory
2. Edit files as needed
3. Commit and push changes
4. Module will be updated in Sandbox automatically

### View Logs

Check deployment logs in GitHub Actions:
1. Repository → Actions tab
2. Click on latest workflow run
3. View detailed logs

### Rollback Changes

If you pushed something wrong:

```bash
# Reset to previous commit
git reset --hard HEAD~1

# Force push (use with caution!)
git push origin sandbox --force
```

Or use the server-side rollback:
- See [Rollback Guide](04-ROLLBACK-GUIDE.md)

## Troubleshooting in Replit

### Issue: Git authentication failed

**Solution**:
1. Check if `GITHUB_TOKEN` secret is set correctly
2. Verify token has `repo` and `workflow` permissions
3. Regenerate token if needed

### Issue: Cannot push to repository

**Solution**:
```bash
# Configure git credentials
git config user.name "Your Name"
git config user.email "your.email@example.com"

# Try pushing again
git push origin sandbox
```

### Issue: Merge conflicts

**Solution**:
```bash
# Pull latest changes
git pull origin sandbox

# Resolve conflicts in editor
# Look for <<<<<<< HEAD markers

# After resolving
git add .
git commit -m "Resolve merge conflicts"
git push origin sandbox
```

### Issue: Repl is slow

**Solution**:
- Replit free tier has limited resources
- Consider upgrading to Replit Hacker plan
- Or develop locally and use Replit only for quick edits

## Tips and Tricks

1. **Use .gitignore**: Don't commit temporary files
2. **Test before pushing**: Ensure code is valid
3. **Small commits**: Make focused, single-purpose commits
4. **Pull before push**: Always sync before pushing
5. **Document changes**: Write clear commit messages

## Alternative: Local Development

If Replit doesn't meet your needs, you can develop locally:

1. Clone repository locally
2. Edit files with your preferred IDE
3. Commit and push to sandbox branch
4. Deployment happens automatically

See [Local Development Setup](06-TROUBLESHOOTING.md#local-development-setup) for details.

## Next Steps

- [Deployment Guide](03-DEPLOYMENT-GUIDE.md) - Promote code through environments
- [Rollback Guide](04-ROLLBACK-GUIDE.md) - Rollback if something goes wrong

## Quick Reference

```bash
# Check status
git status

# Commit and push (helper script)
./scripts/replit/commit_push.sh

# Sync with remote
./scripts/replit/sync_sandbox.sh

# View recent commits
git log --oneline -10

# Discard local changes
git checkout -- filename.py

# Create new branch (not recommended for normal workflow)
git checkout -b feature/my-feature
```

