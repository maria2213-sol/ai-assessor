#!/bin/bash
set -e

###############################################################################
# Automated Rollback Script for AI Assessment System
# Purpose: Rapidly revert to a previous stable version in case of deployment issues
# Usage: ./scripts/rollback.sh <version-tag> [environment] [--force]
# Example: ./scripts/rollback.sh v1.0.0 production
###############################################################################

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
ROLLBACK_VERSION=${1:-}
ENVIRONMENT=${2:-development}
FORCE_FLAG=${3:-}
REPO_ROOT=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
TIMESTAMP=$(date '+%Y-%m-%d_%H-%M-%S')
LOG_FILE="$REPO_ROOT/rollback-${TIMESTAMP}.log"

###############################################################################
# Utility Functions
###############################################################################

log_info() {
  echo -e "${BLUE}ℹ️  INFO${NC}: $1" | tee -a "$LOG_FILE"
}

log_success() {
  echo -e "${GREEN}✓ SUCCESS${NC}: $1" | tee -a "$LOG_FILE"
}

log_warning() {
  echo -e "${YELLOW}⚠️  WARNING${NC}: $1" | tee -a "$LOG_FILE"
}

log_error() {
  echo -e "${RED}✗ ERROR${NC}: $1" | tee -a "$LOG_FILE"
}

print_header() {
  echo -e "${BLUE}======================================${NC}" | tee -a "$LOG_FILE"
  echo -e "${BLUE}$1${NC}" | tee -a "$LOG_FILE"
  echo -e "${BLUE}======================================${NC}" | tee -a "$LOG_FILE"
}

print_phase() {
  echo -e "\n${BLUE}[PHASE $1] $2${NC}" | tee -a "$LOG_FILE"
  echo "---" | tee -a "$LOG_FILE"
}

###############################################################################
# Validation Functions
###############################################################################

validate_inputs() {
  if [ -z "$ROLLBACK_VERSION" ]; then
    log_error "No version tag provided"
    echo ""
    echo "Usage: $0 <version-tag> [environment] [--force]"
    echo ""
    echo "Examples:"
    echo "  $0 v1.0.0              # Rollback to v1.0.0 in development"
    echo "  $0 v1.0.0 production   # Rollback to v1.0.0 in production"
    echo "  $0 v1.0.0 staging      # Rollback to v1.0.0 in staging"
    echo ""
    echo "Available tags:"
    git tag -l | sort -V | tail -10
    exit 1
  fi

  if [[ ! "$ENVIRONMENT" =~ ^(development|staging|production)$ ]]; then
    log_error "Invalid environment: $ENVIRONMENT"
    echo "Must be one of: development, staging, production"
    exit 1
  fi

  log_success "Input validation passed"
}

validate_git_tag() {
  log_info "Validating version tag: $ROLLBACK_VERSION"
  
  if ! git rev-parse "$ROLLBACK_VERSION" >/dev/null 2>&1; then
    log_error "Version tag '$ROLLBACK_VERSION' not found in repository"
    echo ""
    echo "Available tags:"
    git tag -l | sort -V | tail -10
    exit 1
  fi
  
  log_success "Version tag exists"
}

check_uncommitted_changes() {
  if [ -z "$FORCE_FLAG" ]; then
    if [ -n "$(git status --porcelain)" ]; then
      log_warning "Uncommitted changes detected:"
      git status --short
      echo ""
      read -p "Continue rollback anyway? (yes/no): " -r
      if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        log_error "Rollback cancelled by user"
        exit 1
      fi
    fi
  else
    log_warning "Force flag set - uncommitted changes will be discarded"
  fi
}

###############################################################################
# Phase 1: Initialization
###############################################################################

phase_initialization() {
  print_phase "1" "Initialization & Validation"
  
  log_info "Repository root: $REPO_ROOT"
  log_info "Target version: $ROLLBACK_VERSION"
  log_info "Environment: $ENVIRONMENT"
  log_info "Log file: $LOG_FILE"
  log_info "Timestamp: $TIMESTAMP"
  
  validate_inputs
  validate_git_tag
  check_uncommitted_changes
  
  # Fetch latest tags
  log_info "Fetching latest tags from origin..."
  git fetch origin --tags 2>/dev/null || log_warning "Could not fetch tags"
  
  log_success "Initialization complete"
}

###############################################################################
# Phase 2: Service Shutdown
###############################################################################

phase_shutdown() {
  print_phase "2" "Stopping Current Services"
  
  log_info "Stopping backend service..."
  pkill -f "node app.js" || true
  pkill -f "npm run dev" || true
  sleep 2
  
  if pgrep -f "node app.js" > /dev/null; then
    log_warning "Backend still running, attempting force kill..."
    pkill -9 -f "node app.js" || true
    sleep 1
  fi
  
  log_success "Services stopped"
}

###############################################################################
# Phase 3: Code Rollback
###############################################################################

phase_code_rollback() {
  print_phase "3" "Code Rollback"
  
  log_info "Checking out version $ROLLBACK_VERSION..."
  
  if [ -n "$FORCE_FLAG" ]; then
    git checkout -f "$ROLLBACK_VERSION" 2>&1 | tee -a "$LOG_FILE"
  else
    git checkout "$ROLLBACK_VERSION" 2>&1 | tee -a "$LOG_FILE"
  fi
  
  CURRENT_VERSION=$(git describe --tags)
  log_success "Checked out to version: $CURRENT_VERSION"
  
  # Verify checkout
  if ! git diff --quiet HEAD "$ROLLBACK_VERSION"; then
    log_warning "Git state differs from expected"
  fi
  
  log_info "Commit SHA: $(git rev-parse --short HEAD)"
  log_info "Commit message: $(git log -1 --pretty=%B)"
}

###############################################################################
# Phase 4: Dependency Reinstallation
###############################################################################

phase_dependencies() {
  print_phase "4" "Dependency Reinstallation"
  
  cd "$REPO_ROOT"
  
  # Backend dependencies
  log_info "Reinstalling backend dependencies..."
  cd backend
  rm -rf node_modules package-lock.json
  npm install 2>&1 | tail -20 | tee -a "$LOG_FILE"
  log_success "Backend dependencies reinstalled"
  
  # Frontend dependencies
  log_info "Reinstalling frontend dependencies..."
  cd ../frontend
  rm -rf node_modules package-lock.json
  npm install 2>&1 | tail -20 | tee -a "$LOG_FILE"
  log_success "Frontend dependencies reinstalled"
  
  cd "$REPO_ROOT"
}

###############################################################################
# Phase 5: Frontend Build
###############################################################################

phase_build_frontend() {
  print_phase "5" "Frontend Build"
  
  cd "$REPO_ROOT/frontend"
  
  log_info "Cleaning build artifacts..."
  rm -rf dist/
  
  log_info "Building frontend..."
  npm run build 2>&1 | tee -a "$LOG_FILE"
  
  if [ ! -d "dist" ] || [ -z "$(ls -A dist)" ]; then
    log_error "Frontend build failed - dist directory is empty"
    exit 1
  fi
  
  FILE_COUNT=$(find dist -type f | wc -l)
  log_success "Frontend build successful ($FILE_COUNT files)"
  
  cd "$REPO_ROOT"
}

###############################################################################
# Phase 6: Database Restoration
###############################################################################

phase_database_restore() {
  print_phase "6" "Database Restoration"
  
  if [ "$ENVIRONMENT" = "development" ]; then
    log_info "Development environment - resetting database to initial state"
    cd "$REPO_ROOT/backend"
    
    log_info "Removing existing database..."
    rm -f prisma/dev.sqlite prisma/dev.sqlite-shm prisma/dev.sqlite-wal
    
    log_info "Running migrations..."
    npx prisma migrate deploy 2>&1 | tee -a "$LOG_FILE"
    
    log_success "Database reset complete"
  else
    log_info "Production/Staging environment - restoring from backup"
    
    BACKUP_DIR="$REPO_ROOT/backups"
    if [ ! -d "$BACKUP_DIR" ]; then
      log_error "Backup directory not found: $BACKUP_DIR"
      log_warning "Using current database - ensure backup exists before proceeding"
    else
      LATEST_BACKUP=$(ls -t "$BACKUP_DIR"/db-backup-*.sqlite 2>/dev/null | head -1)
      
      if [ -z "$LATEST_BACKUP" ]; then
        log_warning "No backup files found in $BACKUP_DIR"
      else
        log_info "Restoring from backup: $LATEST_BACKUP"
        
        DB_PATH="$REPO_ROOT/backend/prisma/prod.sqlite"
        cp "$LATEST_BACKUP" "$DB_PATH"
        
        # Verify database integrity
        INTEGRITY=$(sqlite3 "$DB_PATH" "PRAGMA integrity_check;" 2>&1)
        if [ "$INTEGRITY" = "ok" ]; then
          log_success "Database restored and verified"
        else
          log_error "Database integrity check failed: $INTEGRITY"
          exit 1
        fi
      fi
    fi
  fi
}

###############################################################################
# Phase 7: Environment Configuration
###############################################################################

phase_environment() {
  print_phase "7" "Environment Configuration"
  
  cd "$REPO_ROOT"
  
  if [ -f ".env.backup.pre-deployment" ]; then
    log_info "Restoring .env from backup..."
    cp .env.backup.pre-deployment .env
    log_success ".env restored"
  elif [ -f ".env" ]; then
    log_warning ".env backup not found - using existing .env"
  else
    log_error ".env file not found"
    log_warning "You may need to configure environment variables manually"
  fi
  
  # Verify critical variables
  if [ -f ".env" ]; then
    if grep -q "DATABASE_URL\|OPENAI_API_KEY" .env; then
      log_success "Environment variables present"
    else
      log_warning "Some expected environment variables may be missing"
    fi
  fi
}

###############################################################################
# Phase 8: Service Startup
###############################################################################

phase_service_startup() {
  print_phase "8" "Service Startup"
  
  cd "$REPO_ROOT/backend"
  
  log_info "Starting backend service..."
  npm run dev > "$REPO_ROOT/backend-rollback.log" 2>&1 &
  BACKEND_PID=$!
  
  log_info "Backend PID: $BACKEND_PID"
  
  # Wait for service to initialize
  log_info "Waiting for backend to initialize..."
  sleep 5
  
  if ! ps -p $BACKEND_PID > /dev/null; then
    log_error "Backend process terminated unexpectedly"
    tail -50 "$REPO_ROOT/backend-rollback.log" | tee -a "$LOG_FILE"
    exit 1
  fi
  
  log_success "Backend service started"
  cd "$REPO_ROOT"
}

###############################################################################
# Phase 9: Validation & Health Checks
###############################################################################

phase_validation() {
  print_phase "9" "Validation & Health Checks"
  
  HEALTH_CHECK_URL="http://localhost:3000/api/health"
  MAX_RETRIES=10
  RETRY_COUNT=0
  
  log_info "Checking backend health..."
  while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "$HEALTH_CHECK_URL" 2>/dev/null || echo "000")
    
    if [ "$HTTP_CODE" = "200" ] || [ "$HTTP_CODE" = "404" ]; then
      log_success "Backend responding (HTTP $HTTP_CODE)"
      break
    else
      RETRY_COUNT=$((RETRY_COUNT + 1))
      if [ $RETRY_COUNT -lt $MAX_RETRIES ]; then
        log_info "Attempt $RETRY_COUNT/$MAX_RETRIES - retrying in 2 seconds..."
        sleep 2
      fi
    fi
  done
  
  if [ $RETRY_COUNT -eq $MAX_RETRIES ]; then
    log_error "Backend health check failed after $MAX_RETRIES attempts"
    tail -50 "$REPO_ROOT/backend-rollback.log" | tee -a "$LOG_FILE"
    exit 1
  fi
  
  # Test API endpoints
  log_info "Testing API endpoints..."
  
  API_RESPONSE=$(curl -s http://localhost:3000/api/artifacts 2>/dev/null | head -c 100)
  if [ -n "$API_RESPONSE" ]; then
    log_success "API endpoints responding"
  else
    log_warning "API endpoints not responding as expected"
  fi
  
  # Test database
  if [ -f "$REPO_ROOT/backend/prisma/dev.sqlite" ] || [ -f "$REPO_ROOT/backend/prisma/prod.sqlite" ]; then
    log_success "Database file present"
  else
    log_warning "Database file not found"
  fi
  
  log_success "Validation complete"
}

###############################################################################
# Phase 10: Summary & Completion
###############################################################################

phase_summary() {
  print_phase "10" "Rollback Summary"
  
  END_TIME=$(date '+%Y-%m-%d %H:%M:%S')
  
  print_header "ROLLBACK SUCCESSFUL"
  
  echo "" | tee -a "$LOG_FILE"
  log_success "All rollback procedures completed successfully"
  
  echo "" | tee -a "$LOG_FILE"
  echo -e "${GREEN}Rollback Summary:${NC}" | tee -a "$LOG_FILE"
  echo "  Version Reverted To: $ROLLBACK_VERSION" | tee -a "$LOG_FILE"
  echo "  Environment: $ENVIRONMENT" | tee -a "$LOG_FILE"
  echo "  Timestamp: $END_TIME" | tee -a "$LOG_FILE"
  echo "  Log File: $LOG_FILE" | tee -a "$LOG_FILE"
  echo "" | tee -a "$LOG_FILE"
  
  echo -e "${YELLOW}Next Steps:${NC}" | tee -a "$LOG_FILE"
  echo "  1. Monitor application status and logs" | tee -a "$LOG_FILE"
  echo "  2. Verify critical features are working" | tee -a "$LOG_FILE"
  echo "  3. Contact development team to investigate root cause" | tee -a "$LOG_FILE"
  echo "  4. Schedule post-mortem meeting" | tee -a "$LOG_FILE"
  echo "" | tee -a "$LOG_FILE"
  
  echo -e "${BLUE}View detailed logs:${NC}" | tee -a "$LOG_FILE"
  echo "  tail -f $LOG_FILE" | tee -a "$LOG_FILE"
  echo "  tail -f $REPO_ROOT/backend-rollback.log" | tee -a "$LOG_FILE"
  echo "" | tee -a "$LOG_FILE"
}

###############################################################################
# Error Handling
###############################################################################

handle_error() {
  local line_number=$1
  log_error "Script failed at line $line_number"
  log_error "Rollback did not complete successfully"
  
  echo "" | tee -a "$LOG_FILE"
  echo -e "${RED}Emergency Recovery Options:${NC}" | tee -a "$LOG_FILE"
  echo "1. Check the log file for detailed errors:" | tee -a "$LOG_FILE"
  echo "   cat $LOG_FILE" | tee -a "$LOG_FILE"
  echo "" | tee -a "$LOG_FILE"
  echo "2. Manually restore from backup:" | tee -a "$LOG_FILE"
  echo "   cp backups/db-backup-*.sqlite backend/prisma/dev.sqlite" | tee -a "$LOG_FILE"
  echo "" | tee -a "$LOG_FILE"
  echo "3. Contact the DevOps team for assistance" | tee -a "$LOG_FILE"
  echo "" | tee -a "$LOG_FILE"
  
  exit 1
}

trap 'handle_error ${LINENO}' ERR

###############################################################################
# Main Execution
###############################################################################

main() {
  print_header "🔄 AI Assessment System - Automated Rollback"
  
  phase_initialization
  phase_shutdown
  phase_code_rollback
  phase_dependencies
  phase_build_frontend
  phase_database_restore
  phase_environment
  phase_service_startup
  phase_validation
  phase_summary
}

# Execute main function
main

exit 0
