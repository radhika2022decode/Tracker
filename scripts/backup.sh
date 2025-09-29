#!/bin/bash

# Learning Path Tracker - Backup Script
# This script creates backups of the application and database

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Configuration
BACKUP_DIR="backups"
TIMESTAMP=$(date '+%Y%m%d-%H%M%S')
BACKUP_NAME="learning-path-tracker-backup-$TIMESTAMP"

# Create backup directory
mkdir -p "$BACKUP_DIR"

# Create full backup
create_full_backup() {
    print_status "Creating full backup..."
    
    local backup_path="$BACKUP_DIR/$BACKUP_NAME-full.tar.gz"
    
    # Create backup excluding node_modules and logs
    tar -czf "$backup_path" \
        --exclude='node_modules' \
        --exclude='logs' \
        --exclude='dist' \
        --exclude='backups' \
        --exclude='.git' \
        .
    
    print_success "Full backup created: $backup_path"
}

# Create database backup
create_database_backup() {
    print_status "Creating database backup..."
    
    local db_backup_path="$BACKUP_DIR/$BACKUP_NAME-database.tar.gz"
    
    if [ -d "backend/database" ]; then
        tar -czf "$db_backup_path" backend/database/
        print_success "Database backup created: $db_backup_path"
    else
        print_warning "Database directory not found"
    fi
}

# Create configuration backup
create_config_backup() {
    print_status "Creating configuration backup..."
    
    local config_backup_path="$BACKUP_DIR/$BACKUP_NAME-config.tar.gz"
    
    tar -czf "$config_backup_path" \
        --exclude='node_modules' \
        package.json \
        frontend/package.json \
        backend/package.json \
        backend/prisma/ \
        docker-compose.yml \
        .env* \
        2>/dev/null || true
    
    print_success "Configuration backup created: $config_backup_path"
}

# Restore from backup
restore_backup() {
    local backup_file="$1"
    
    if [ -z "$backup_file" ]; then
        print_error "Backup file not specified"
        print_error "Usage: $0 restore <backup_file>"
        exit 1
    fi
    
    if [ ! -f "$backup_file" ]; then
        print_error "Backup file not found: $backup_file"
        exit 1
    fi
    
    print_status "Restoring from backup: $backup_file"
    
    # Create restore directory
    local restore_dir="restore-$TIMESTAMP"
    mkdir -p "$restore_dir"
    
    # Extract backup
    tar -xzf "$backup_file" -C "$restore_dir"
    
    print_success "Backup restored to: $restore_dir"
    print_status "Please review the restored files before replacing current installation"
}

# Clean old backups
clean_old_backups() {
    local days_to_keep="$1"
    
    if [ -z "$days_to_keep" ]; then
        days_to_keep=7
    fi
    
    print_status "Cleaning backups older than $days_to_keep days..."
    
    find "$BACKUP_DIR" -name "*.tar.gz" -mtime +$days_to_keep -delete
    
    print_success "Old backups cleaned"
}

# List backups
list_backups() {
    print_status "Available backups:"
    
    if [ -d "$BACKUP_DIR" ]; then
        ls -la "$BACKUP_DIR"/*.tar.gz 2>/dev/null || print_warning "No backups found"
    else
        print_warning "Backup directory not found"
    fi
}

# Show usage
usage() {
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  full                    - Create full backup"
    echo "  database                - Create database backup"
    echo "  config                  - Create configuration backup"
    echo "  all                     - Create all backups"
    echo "  restore <backup_file>   - Restore from backup"
    echo "  clean [days]            - Clean old backups (default: 7 days)"
    echo "  list                    - List available backups"
    echo ""
}

# Main execution
case "$1" in
    "full")
        create_full_backup
        ;;
    "database")
        create_database_backup
        ;;
    "config")
        create_config_backup
        ;;
    "all")
        create_full_backup
        create_database_backup
        create_config_backup
        ;;
    "restore")
        restore_backup "$2"
        ;;
    "clean")
        clean_old_backups "$2"
        ;;
    "list")
        list_backups
        ;;
    *)
        usage
        exit 1
        ;;
esac
