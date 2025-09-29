#!/bin/bash

# Learning Path Tracker - Testing Script
# This script runs all tests and checks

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

# Test backend
test_backend() {
    print_status "Running backend tests..."
    
    cd backend
    
    # Install test dependencies if needed
    if ! npm list --depth=0 jest > /dev/null 2>&1; then
        print_status "Installing test dependencies..."
        npm install --save-dev jest supertest
    fi
    
    # Run tests
    npm test || {
        print_error "Backend tests failed"
        cd ..
        return 1
    }
    
    cd ..
    print_success "Backend tests passed"
}

# Test frontend
test_frontend() {
    print_status "Running frontend tests..."
    
    cd frontend
    
    # Run tests
    npm test || {
        print_error "Frontend tests failed"
        cd ..
        return 1
    }
    
    cd ..
    print_success "Frontend tests passed"
}

# Test API endpoints
test_api() {
    print_status "Testing API endpoints..."
    
    # Check if backend is running
    if ! curl -f -s http://localhost:5000/health > /dev/null; then
        print_error "Backend is not running. Start it first with: npm run dev"
        return 1
    fi
    
    # Test health endpoint
    if curl -f -s http://localhost:5000/health > /dev/null; then
        print_success "Health endpoint: OK"
    else
        print_error "Health endpoint: Failed"
        return 1
    fi
    
    # Test other endpoints
    local endpoints=("/api/goals" "/api/progress" "/api/suggestions")
    
    for endpoint in "${endpoints[@]}"; do
        if curl -f -s "http://localhost:5000$endpoint" > /dev/null; then
            print_success "Endpoint $endpoint: OK"
        else
            print_warning "Endpoint $endpoint: Failed (may be expected if no data)"
        fi
    done
}

# Lint code
lint_code() {
    print_status "Linting code..."
    
    # Backend linting
    cd backend
    if command -v eslint &> /dev/null; then
        eslint . --ext .js || print_warning "Backend linting issues found"
    else
        print_warning "ESLint not installed, skipping backend linting"
    fi
    cd ..
    
    # Frontend linting
    cd frontend
    if command -v eslint &> /dev/null; then
        eslint . --ext .js,.jsx || print_warning "Frontend linting issues found"
    else
        print_warning "ESLint not installed, skipping frontend linting"
    fi
    cd ..
    
    print_success "Code linting completed"
}

# Security check
security_check() {
    print_status "Running security checks..."
    
    # Check for security vulnerabilities
    cd backend
    npm audit || print_warning "Backend security vulnerabilities found"
    cd ..
    
    cd frontend
    npm audit || print_warning "Frontend security vulnerabilities found"
    cd ..
    
    print_success "Security check completed"
}

# Performance test
performance_test() {
    print_status "Running performance tests..."
    
    # Check if backend is running
    if ! curl -f -s http://localhost:5000/health > /dev/null; then
        print_error "Backend is not running. Start it first with: npm run dev"
        return 1
    fi
    
    # Simple performance test using curl
    local start_time=$(date +%s%3N)
    curl -f -s http://localhost:5000/health > /dev/null
    local end_time=$(date +%s%3N)
    local response_time=$((end_time - start_time))
    
    if [ $response_time -lt 1000 ]; then
        print_success "Performance test: ${response_time}ms (Good)"
    elif [ $response_time -lt 2000 ]; then
        print_warning "Performance test: ${response_time}ms (Acceptable)"
    else
        print_error "Performance test: ${response_time}ms (Slow)"
    fi
}

# Run all tests
run_all_tests() {
    print_status "Running all tests..."
    
    local failed_tests=0
    
    test_backend || ((failed_tests++))
    test_frontend || ((failed_tests++))
    test_api || ((failed_tests++))
    lint_code || ((failed_tests++))
    security_check || ((failed_tests++))
    performance_test || ((failed_tests++))
    
    if [ $failed_tests -eq 0 ]; then
        print_success "All tests passed!"
    else
        print_warning "$failed_tests test suites had issues"
    fi
    
    return $failed_tests
}

# Show usage
usage() {
    echo "Usage: $0 <command>"
    echo ""
    echo "Commands:"
    echo "  backend       - Run backend tests"
    echo "  frontend      - Run frontend tests"
    echo "  api           - Test API endpoints"
    echo "  lint          - Lint code"
    echo "  security      - Run security checks"
    echo "  performance   - Run performance tests"
    echo "  all           - Run all tests"
    echo ""
}

# Main execution
case "$1" in
    "backend")
        test_backend
        ;;
    "frontend")
        test_frontend
        ;;
    "api")
        test_api
        ;;
    "lint")
        lint_code
        ;;
    "security")
        security_check
        ;;
    "performance")
        performance_test
        ;;
    "all")
        run_all_tests
        ;;
    *)
        usage
        exit 1
        ;;
esac