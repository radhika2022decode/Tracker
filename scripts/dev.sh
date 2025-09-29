#!/bin/bash

# Learning Path Tracker - Development Script
# This script starts the development environment

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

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

# Check if dependencies are installed
check_dependencies() {
    print_status "Checking dependencies..."
    
    if [ ! -d "node_modules" ]; then
        print_error "Root dependencies not found. Run './scripts/setup.sh' first."
        exit 1
    fi
    
    if [ ! -d "frontend/node_modules" ]; then
        print_error "Frontend dependencies not found. Run './scripts/setup.sh' first."
        exit 1
    fi
    
    if [ ! -d "backend/node_modules" ]; then
        print_error "Backend dependencies not found. Run './scripts/setup.sh' first."
        exit 1
    fi
    
    print_success "Dependencies check passed"
}

# Check if environment files exist
check_env_files() {
    print_status "Checking environment files..."
    
    if [ ! -f "frontend/.env" ]; then
        print_warning "Frontend .env file not found. Creating default..."
        cat > frontend/.env << 'EOF'
VITE_API_URL=http://localhost:5000
VITE_APP_NAME=Learning Path Tracker
VITE_APP_VERSION=1.0.0
EOF
    fi
    
    if [ ! -f "backend/.env" ]; then
        print_warning "Backend .env file not found. Creating default..."
        cat > backend/.env << 'EOF'
# Server Configuration
PORT=5000
NODE_ENV=development

# Database
DATABASE_URL="file:./database/dev.db"

# AI Configuration
OLLAMA_URL=http://localhost:11434
OLLAMA_MODEL=llama2

# CORS
CORS_ORIGIN=http://localhost:5173

# Logging
LOG_LEVEL=debug
EOF
    fi
    
    print_success "Environment files check passed"
}

# Check if database is set up
check_database() {
    print_status "Checking database setup..."
    
    if [ ! -f "backend/prisma/schema.prisma" ]; then
        print_warning "Database schema not found. Creating basic schema..."
        mkdir -p backend/prisma
        cat > backend/prisma/schema.prisma << 'EOF'
// This is your Prisma schema file
generator client {
  provider = "prisma-client-js"
}

datasource db {
  provider = "sqlite"
  url      = env("DATABASE_URL")
}

model Goal {
  id          String   @id @default(cuid())
  title       String
  description String?
  category    String
  priority    String   @default("medium")
  status      String   @default("active")
  progress    Int      @default(0)
  targetDate  DateTime?
  createdAt   DateTime @default(now())
  updatedAt   DateTime @updatedAt
  
  milestones  Milestone[]
  activities  Activity[]
  
  @@map("goals")
}

model Milestone {
  id          String   @id @default(cuid())
  title       String
  description String?
  completed   Boolean  @default(false)
  dueDate     DateTime?
  completedAt DateTime?
  goalId      String
  goal        Goal     @relation(fields: [goalId], references: [id], onDelete: Cascade)
  createdAt   DateTime @default(now())
  updatedAt   DateTime @updatedAt
  
  @@map("milestones")
}

model Activity {
  id          String   @id @default(cuid())
  title       String
  description String?
  type        String   // study, practice, review, etc.
  duration    Int?     // in minutes
  completed   Boolean  @default(false)
  scheduledAt DateTime?
  completedAt DateTime?
  goalId      String
  goal        Goal     @relation(fields: [goalId], references: [id], onDelete: Cascade)
  createdAt   DateTime @default(now())
  updatedAt   DateTime @updatedAt
  
  @@map("activities")
}
EOF
    fi
    
    print_success "Database schema check passed"
}

# Check if Ollama is running
check_ollama() {
    print_status "Checking Ollama availability..."
    
    if curl -s http://localhost:11434/api/version > /dev/null 2>&1; then
        print_success "Ollama is running"
    else
        print_warning "Ollama is not running or not accessible"
        print_warning "AI features will not be available"
        print_warning "Install Ollama from https://ollama.ai and run 'ollama serve'"
    fi
}

# Setup database
setup_database() {
    print_status "Setting up database..."
    
    cd backend
    
    # Generate Prisma client
    npx prisma generate
    
    # Push schema to database
    npx prisma db push
    
    print_success "Database setup completed"
    
    cd ..
}

# Start development servers
start_dev_servers() {
    print_status "Starting development servers..."
    
    # Create a trap to kill all background processes when script exits
    trap 'kill $(jobs -p) 2>/dev/null' EXIT
    
    # Start backend server
    print_status "Starting backend server on http://localhost:5000"
    cd backend
    npm run dev &
    BACKEND_PID=$!
    cd ..
    
    # Wait a moment for backend to start
    sleep 3
    
    # Start frontend server
    print_status "Starting frontend server on http://localhost:5173"
    cd frontend
    npm run dev &
    FRONTEND_PID=$!
    cd ..
    
    # Wait a moment for frontend to start
    sleep 3
    
    print_success "Development servers started!"
    echo ""
    echo "🚀 Application is running:"
    echo "   Frontend: http://localhost:5173"
    echo "   Backend:  http://localhost:5000"
    echo ""
    echo "Press Ctrl+C to stop all servers"
    echo ""
    
    # Wait for user to stop servers
    wait
}

# Show help
show_help() {
    echo "Learning Path Tracker - Development Script"
    echo ""
    echo "Usage: $0 [options]"
    echo ""
    echo "Options:"
    echo "  -h, --help     Show this help message"
    echo "  --no-db        Skip database setup"
    echo "  --check-only   Only run checks, don't start servers"
    echo ""
    echo "Examples:"
    echo "  $0              # Start development environment"
    echo "  $0 --check-only # Only run environment checks"
    echo "  $0 --no-db      # Skip database setup"
}

# Main function
main() {
    local skip_db=false
    local check_only=false
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            --no-db)
                skip_db=true
                shift
                ;;
            --check-only)
                check_only=true
                shift
                ;;
            *)
                print_error "Unknown option: $1"
                show_help
                exit 1
                ;;
        esac
    done
    
    echo "🚀 Learning Path Tracker Development"
    echo "===================================="
    
    check_dependencies
    check_env_files
    check_database
    check_ollama
    
    if [ "$skip_db" = false ]; then
        setup_database
    fi
    
    if [ "$check_only" = true ]; then
        print_success "All checks completed successfully!"
        exit 0
    fi
    
    start_dev_servers
}

main "$@"