#!/bin/bash

# Learning Path Tracker - Monitoring Script
# This script monitors the application and performs health checks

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
APP_NAME="learning-path-tracker"
BACKEND_URL="http://localhost:5000"
FRONTEND_URL="http://localhost:4173"
LOG_FILE="logs/monitor.log"

# Create logs directory if it doesn't exist
mkdir -p logs

# Check if application is running
check_process() {
    if pgrep -f "node.*server.js" > /dev/null; then
        print_success "Backend process is running"
        return 0
    else
        print_error "Backend process is not running"
        return 1
    fi
}

# Check health endpoint
check_health() {
    local url="$1"
    local service_name="$2"
    
    if curl -f -s "$url/health" > /dev/null; then
        print_success "$service_name health check passed"
        return 0
    else
        print_error "$service_name health check failed"
        return 1
    fi
}

# Check disk space
check_disk_space() {
    local usage=$(df -h . | awk 'NR==2 {print $5}' | sed 's/%//')
    
    if [ "$usage" -gt 80 ]; then
        print_warning "Disk usage is high: ${usage}%"
        return 1
    else
        print_success "Disk usage is normal: ${usage}%"
        return 0
    fi
}

# Check memory usage
check_memory() {
    local mem_usage=$(free | grep Mem | awk '{printf "%.0f", $3/$2 * 100}')
    
    if [ "$mem_usage" -gt 80 ]; then
        print_warning "Memory usage is high: ${mem_usage}%"
        return 1
    else
        print_success "Memory usage is normal: ${mem_usage}%"
        return 0
    fi
}

# Check database
check_database() {
    if [ -f "backend/database/dev.db" ] || [ -f "backend/database/prod.db" ]; then
        print_success "Database file exists"
        return 0
    else
        print_error "Database file not found"
        return 1
    fi
}

# Check logs for errors
check_logs() {
    local error_count=$(grep -c "ERROR" logs/app.log 2>/dev/null || echo "0")
    
    if [ "$error_count" -gt 0 ]; then
        print_warning "Found $error_count errors in logs"
        return 1
    else
        print_success "No errors found in logs"
        return 0
    fi
}

# Generate monitoring report
generate_report() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    echo "=== Monitoring Report - $timestamp ===" >> "$LOG_FILE"
    
    # Run all checks
    check_process && echo "✓ Process: Running" >> "$LOG_FILE" || echo "✗ Process: Not Running" >> "$LOG_FILE"
    check_health "$BACKEND_URL" "Backend" && echo "✓ Backend Health: OK" >> "$LOG_FILE" || echo "✗ Backend Health: Failed" >> "$LOG_FILE"
    check_disk_space && echo "✓ Disk Space: OK" >> "$LOG_FILE" || echo "✗ Disk Space: Warning" >> "$LOG_FILE"
    check_memory && echo "✓ Memory: OK" >> "$LOG_FILE" || echo "✗ Memory: Warning" >> "$LOG_FILE"
    check_database && echo "✓ Database: OK" >> "$LOG_FILE" || echo "✗ Database: Missing" >> "$LOG_FILE"
    check_logs && echo "✓ Logs: Clean" >> "$LOG_FILE" || echo "✗ Logs: Errors Found" >> "$LOG_FILE"
    
    echo "================================" >> "$LOG_FILE"
    echo "" >> "$LOG_FILE"
}

# Main monitoring function
monitor() {
    print_status "Starting monitoring check..."
    
    local failed_checks=0
    
    check_process || ((failed_checks++))
    check_health "$BACKEND_URL" "Backend" || ((failed_checks++))
    check_disk_space || ((failed_checks++))
    check_memory || ((failed_checks++))
    check_database || ((failed_checks++))
    check_logs || ((failed_checks++))
    
    if [ $failed_checks -eq 0 ]; then
        print_success "All checks passed"
    else
        print_warning "$failed_checks checks failed"
    fi
    
    # Generate report
    generate_report
    
    return $failed_checks
}

# Restart application if unhealthy
restart_if_unhealthy() {
    print_status "Checking application health..."
    
    if ! check_process || ! check_health "$BACKEND_URL" "Backend"; then
        print_warning "Application is unhealthy, attempting restart..."
        
        # Stop existing process
        pkill -f "node.*server.js" || true
        sleep 5
        
        # Start application
        cd backend
        nohup npm start > ../logs/app.log 2>&1 &
        cd ..
        
        # Wait for startup
        sleep 10
        
        # Check if restart was successful
        if check_process && check_health "$BACKEND_URL" "Backend"; then
            print_success "Application restarted successfully"
        else
            print_error "Failed to restart application"
            exit 1
        fi
    else
        print_success "Application is healthy"
    fi
}

# Show usage
usage() {
    echo "Usage: $0 <command>"
    echo ""
    echo "Commands:"
    echo "  check       - Perform health checks"
    echo "  report      - Generate monitoring report"
    echo "  restart     - Restart if unhealthy"
    echo "  watch       - Continuous monitoring"
    echo ""
}

# Watch mode (continuous monitoring)
watch_mode() {
    print_status "Starting continuous monitoring (check every 60 seconds)..."
    
    while true; do
        monitor
        sleep 60
    done
}

# Main execution
case "$1" in
    "check")
        monitor
        ;;
    "report")
        generate_report
        print_success "Report generated: $LOG_FILE"
        ;;
    "restart")
        restart_if_unhealthy
        ;;
    "watch")
        watch_mode
        ;;
    *)
        usage
        exit 1
        ;;
esac