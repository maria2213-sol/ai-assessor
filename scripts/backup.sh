#!/bin/bash

###############################################################################
# Pre-Deployment Backup Script for AI Assessment System
# Purpose: Create comprehensive backups before deployment
# Usage: ./scripts/backup.sh [environment]
# Example: ./scripts/backup.sh production
###############################################################################

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
ENVIRONMENT=${1:-development}
REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
TIMESTAMP=$(date '+%Y-%m-%d_%H-%M-%S')
BACKUP_DIR="$REPO_ROOT/backups"
GIT_TAG=$(git describe --tags 2>/dev/null || git rev-parse --short HEAD)

# Functions
log_info() {
  echo -e "${BLUE}ℹ️  INFO${NC}: $1"
}

log_success() {
  echo -e "${GREEN}✓ SUCCESS${NC}: $1"
}

log_error() {
  echo -e "${RED}✗ ERROR${NC}: $1"
}

log_warning() {
  echo -e "${YELLOW}⚠️  WARNING${NC}: $1"
}

# Create backup directory
mkdir -p "$BACKUP_DIR"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Pre-Deployment Backup Script${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

log_info "Environment: $ENVIRONMENT"
log_info "Backup directory: $BACKUP_DIR"
log_info "Timestamp: $TIMESTAMP"
log_info "Current version: $GIT_TAG"
echo ""

# Backup 1: Database
log_info "Backing up database..."
if [ -f "$REPO_ROOT/backend/prisma/dev.sqlite" ]; then
  cp "$REPO_ROOT/backend/prisma/dev.sqlite" "$BACKUP_DIR/db-backup-${TIMESTAMP}.sqlite"
  SIZE=$(du -h "$BACKUP_DIR/db-backup-${TIMESTAMP}.sqlite" | cut -f1)
  log_success "Database backed up ($SIZE)"
elif [ -f "$REPO_ROOT/backend/prisma/prod.sqlite" ]; then
  cp "$REPO_ROOT/backend/prisma/prod.sqlite" "$BACKUP_DIR/db-backup-${TIMESTAMP}.sqlite"
  SIZE=$(du -h "$BACKUP_DIR/db-backup-${TIMESTAMP}.sqlite" | cut -f1)
  log_success "Database backed up ($SIZE)"
else
  log_warning "No database file found"
fi

# Backup 2: Environment variables
log_info "Backing up environment configuration..."
if [ -f "$REPO_ROOT/.env" ]; then
  cp "$REPO_ROOT/.env" "$BACKUP_DIR/.env.backup-${TIMESTAMP}"
  log_success "Environment configuration backed up"
  
  # Create clean copy for restoration
  cp "$REPO_ROOT/.env" "$REPO_ROOT/.env.backup.pre-deployment"
else
  log_warning "No .env file found"
fi

# Backup 3: Git information
log_info "Backing up Git metadata..."
cat > "$BACKUP_DIR/git-info-${TIMESTAMP}.txt" <<EOF
Backup Timestamp: $TIMESTAMP
Environment: $ENVIRONMENT

Git Information:
  Current Branch: $(git rev-parse --abbrev-ref HEAD)
  Current Commit: $(git rev-parse HEAD)
  Current Tag: $GIT_TAG
  Current Version: $(git describe --tags --long 2>/dev/null || "unknown")

Recent Commits:
$(git log --oneline -10)

Git Status:
$(git status --short)

Git Diff with Previous Tag:
$(git diff $(git describe --tags --abbrev=0 2>/dev/null || "HEAD~1") --stat 2>/dev/null || "No previous tag found")

Dependencies Versions:
Backend:
  Node.js: $(node --version)
  npm: $(npm --version)
  $(cd backend && npm list --depth=0 2>/dev/null | tail -10)

EOF

log_success "Git metadata backed up"

# Backup 4: Database metrics
log_info "Backing up database metrics..."
if [ -f "$REPO_ROOT/backend/prisma/dev.sqlite" ] || [ -f "$REPO_ROOT/backend/prisma/prod.sqlite" ]; then
  DB_FILE="$REPO_ROOT/backend/prisma/dev.sqlite"
  [ -f "$REPO_ROOT/backend/prisma/prod.sqlite" ] && DB_FILE="$REPO_ROOT/backend/prisma/prod.sqlite"
  
  sqlite3 "$DB_FILE" > "$BACKUP_DIR/db-metrics-${TIMESTAMP}.txt" <<EOF
Database Metrics - $TIMESTAMP

Table Row Counts:
SELECT name as table_name, COUNT(*) as row_count 
FROM sqlite_master 
JOIN (
  SELECT 'artifacts' as name, COUNT(*) as COUNT FROM artifacts
  UNION ALL
  SELECT 'scores', COUNT(*) FROM scores
  UNION ALL
  SELECT 'rubrics', COUNT(*) FROM rubrics
) 
ON table_name = name
GROUP BY name;

Database Size:
PRAGMA page_count;
PRAGMA page_size;

Recent Artifacts (last 5):
SELECT id, student_name, rubric_id, created_at FROM artifacts ORDER BY created_at DESC LIMIT 5;

Recent Scores (last 5):
SELECT id, artifact_id, overall_score, created_at FROM scores ORDER BY created_at DESC LIMIT 5;
EOF
  
  log_success "Database metrics backed up"
fi

# Backup 5: Build artifacts
log_info "Backing up build artifacts..."
if [ -d "$REPO_ROOT/frontend/dist" ]; then
  tar -czf "$BACKUP_DIR/frontend-dist-${TIMESTAMP}.tar.gz" -C "$REPO_ROOT/frontend" dist/ 2>/dev/null
  SIZE=$(du -h "$BACKUP_DIR/frontend-dist-${TIMESTAMP}.tar.gz" | cut -f1)
  log_success "Frontend build backed up ($SIZE)"
fi

if [ -d "$REPO_ROOT/backend/node_modules" ]; then
  tar -czf "$BACKUP_DIR/backend-node_modules-${TIMESTAMP}.tar.gz" -C "$REPO_ROOT/backend" node_modules/ 2>/dev/null
  SIZE=$(du -h "$BACKUP_DIR/backend-node_modules-${TIMESTAMP}.tar.gz" | cut -f1)
  log_success "Backend node_modules backed up ($SIZE)"
fi

# Cleanup old backups (keep last 10)
log_info "Cleaning up old backups..."
BACKUP_COUNT=$(ls -1 "$BACKUP_DIR"/db-backup-*.sqlite 2>/dev/null | wc -l)
if [ "$BACKUP_COUNT" -gt 10 ]; then
  ls -t "$BACKUP_DIR"/db-backup-*.sqlite | tail -n +11 | xargs rm -f
  log_success "Removed old backups (kept 10 most recent)"
fi

# Generate backup manifest
cat > "$BACKUP_DIR/BACKUP_MANIFEST_${TIMESTAMP}.txt" <<EOF
Backup Manifest - $TIMESTAMP

Environment: $ENVIRONMENT
Version: $GIT_TAG

Backed Up Files:
EOF

ls -lh "$BACKUP_DIR"/* 2>/dev/null | grep "backup-${TIMESTAMP}\|BACKUP_MANIFEST_${TIMESTAMP}" | awk '{print "  " $9 " (" $5 ")"}' >> "$BACKUP_DIR/BACKUP_MANIFEST_${TIMESTAMP}.txt"

echo "" >> "$BACKUP_DIR/BACKUP_MANIFEST_${TIMESTAMP}.txt"
echo "Restore Instructions:" >> "$BACKUP_DIR/BACKUP_MANIFEST_${TIMESTAMP}.txt"
echo "  1. Database: cp backups/db-backup-${TIMESTAMP}.sqlite backend/prisma/dev.sqlite" >> "$BACKUP_DIR/BACKUP_MANIFEST_${TIMESTAMP}.txt"
echo "  2. Environment: cp backups/.env.backup-${TIMESTAMP} .env" >> "$BACKUP_DIR/BACKUP_MANIFEST_${TIMESTAMP}.txt"
echo "  3. Run rollback script: ./scripts/rollback.sh <version>" >> "$BACKUP_DIR/BACKUP_MANIFEST_${TIMESTAMP}.txt"

log_success "Backup manifest created"

echo ""
echo -e "${GREEN}========================================${NC}"
log_success "All backups completed successfully!"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Backup Directory: $BACKUP_DIR"
echo "Backup Timestamp: $TIMESTAMP"
echo ""
echo "Files backed up:"
ls -1 "$BACKUP_DIR"/*backup*${TIMESTAMP}* 2>/dev/null | sed 's/^/  /'
echo ""
log_info "To view backup manifest: cat $BACKUP_DIR/BACKUP_MANIFEST_${TIMESTAMP}.txt"
echo ""
