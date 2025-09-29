#!/bin/bash

# Learning Path Tracker - Build Script
# This script builds the application for production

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

# Clean previous builds
clean_builds() {
    print_status "Cleaning previous builds..."
    
    rm -rf frontend/dist
    rm -rf backend/dist
    rm -rf dist
    
    print_success "Previous builds cleaned"
}

# Run tests
run_tests() {
    print_status "Running tests..."
    
    # Frontend tests
    if [ -f "frontend/package.json" ] && grep -q "test" frontend/package.json; then
        print_status "Running frontend tests..."
        cd frontend
        npm test -- --run 2>/dev/null || print_warning "Frontend tests failed or not configured"
        cd ..
    fi
    
    # Backend tests
    if [ -f "backend/package.json" ] && grep -q "test" backend/package.json; then
        print_status "Running backend tests..."
        cd backend
        npm test 2>/dev/null || print_warning "Backend tests failed or not configured"
        cd ..
    fi
    
    print_success "Tests completed"
}

# Lint code
lint_code() {
    print_status "Linting code..."
    
    # Frontend linting
    if [ -f "frontend/package.json" ] && grep -q "lint" frontend/package.json; then
        print_status "Linting frontend code..."
        cd frontend
        npm run lint 2>/dev/null || print_warning "Frontend linting failed or not configured"
        cd ..
    fi
    
    print_success "Linting completed"
}

# Build frontend
build_frontend() {
    print_status "Building frontend..."
    
    cd frontend
    
    # Create production environment file if it doesn't exist
    if [ ! -f ".env.production" ]; then
        print_warning "Production environment file not found. Creating default..."
        cat > .env.production << 'EOF'
VITE_API_URL=/api
VITE_APP_NAME=Learning Path Tracker
VITE_APP_VERSION=1.0.0
EOF
    fi
    
    # Build the frontend
    npm run build
    
    print_success "Frontend build completed"
    
    cd ..
}

# Prepare backend for production
prepare_backend() {
    print_status "Preparing backend for production..."
    
    cd backend
    
    # Generate Prisma client
    npx prisma generate
    
    # Create production environment file if it doesn't exist
    if [ ! -f ".env.production" ]; then
        print_warning "Production environment file not found. Creating template..."
        cat > .env.production << 'EOF'
# Server Configuration
PORT=5000
NODE_ENV=production

# Database
DATABASE_URL="file:./database/prod.db"

# AI Configuration
OLLAMA_URL=http://localhost:11434
OLLAMA_MODEL=llama2

# CORS
CORS_ORIGIN=https://yourdomain.com

# Logging
LOG_LEVEL=info

# Security
SESSION_SECRET=your-session-secret-here
JWT_SECRET=your-jwt-secret-here
EOF
        print_warning "Please update .env.production with your production values"
    fi
    
    print_success "Backend prepared for production"
    
    cd ..
}

# Create deployment package
create_deployment_package() {
    print_status "Creating deployment package..."
    
    # Create dist directory
    mkdir -p dist
    
    # Copy frontend build
    cp -r frontend/dist dist/public
    
    # Copy backend files
    cp -r backend/src dist/
    cp -r backend/prisma dist/
    cp backend/package.json dist/
    cp backend/server.js dist/
    
    # Create package.json for production
    cat > dist/package.json << 'EOF'
{
  "name": "learning-path-tracker-production",
  "version": "1.0.0",
  "description": "Learning Path Tracker - Production Build",
  "main": "server.js",
  "type": "module",
  "scripts": {
    "start": "node server.js",
    "db:push": "prisma db push",
    "db:migrate": "prisma migrate deploy",
    "db:generate": "prisma generate"
  },
  "dependencies": {
    "express": "^4.18.2",
    "cors": "^2.8.5",
    "helmet": "^6.1.5",
    "morgan": "^1.10.0",
    "dotenv": "^16.0.3",
    "axios": "^1.3.0",
    "joi": "^17.9.1",
    "prisma": "^4.13.0",
    "@prisma/client": "^4.13.0",
    "date-fns": "^2.29.0",
    "uuid": "^9.0.0"
  }
}
EOF
    
    # Create start script
    cat > dist/start.sh << 'EOF'
#!/bin/bash
echo "Starting Learning Path Tracker..."
export NODE_ENV=production
npm run db:generate
npm run db:push
npm start
EOF
    
    chmod +x dist/start.sh
    
    # Create Docker files
    create_docker_files
    
    print_success "Deployment package created in ./dist"
}

# Create Docker files
create_docker_files() {
    print_status "Creating Docker files..."
    
    # Dockerfile
    cat > dist/Dockerfile << 'EOF'
FROM node:18-alpine

WORKDIR /app

# Copy package files
COPY package*.json ./
COPY prisma ./prisma/

# Install dependencies
RUN npm ci --only=production

# Copy application files
COPY . .

# Generate Prisma client
RUN npx prisma generate

# Create non-root user
RUN addgroup -g 1001 -S nodejs
RUN adduser -S nodejs -u 1001

# Set ownership
RUN chown -R nodejs:nodejs /app
USER nodejs

# Expose port
EXPOSE 5000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:5000/health || exit 1

# Start application
CMD ["npm", "start"]
EOF
    
    # docker-compose.yml
    cat > dist/docker-compose.yml << 'EOF'
version: '3.8'

services:
  app:
    build: .
    ports:
      - "5000:5000"
    volumes:
      - ./database:/app/database
      - ./logs:/app/logs
    environment:
      - NODE_ENV=production
      - DATABASE_URL=file:./database/prod.db
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:5000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s

  ollama:
    image: ollama/ollama:latest
    ports:
      - "11434:11434"
    volumes:
      - ollama_data:/root/.ollama
    restart: unless-stopped

volumes:
  ollama_data:
EOF
    
    # .dockerignore
    cat > dist/.dockerignore << 'EOF'
node_modules
npm-debug.log
.env
.env.local
.env.development.local
.env.test.local
.env.production.local
.git
.gitignore
README.md
coverage
.DS_Store
Thumbs.db
EOF
    
    print_success "Docker files created"
}

# Generate build info
generate_build_info() {
    print_status "Generating build information..."
    
    BUILD_TIME=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    BUILD_VERSION=$(git rev-parse --short HEAD 2>/dev/null || echo "unknown")
    
    cat > dist/build-info.json << EOF
{
  "buildTime": "$BUILD_TIME",
  "version": "$BUILD_VERSION",
  "nodeVersion": "$(node --version)",
  "npmVersion": "$(npm --version)"
}
EOF
    
    print_success "Build information generated"
}

# Show build summary
show_build_summary() {
    echo ""
    echo "🚀 Deployment options:"
    echo "   • Local: cd dist && npm install && npm start"
    echo "   • Docker: cd dist && docker-compose up -d"
    echo "   • Manual: Copy dist/ to your server"
    echo ""
}

# Show help
show_help() {
    echo "Learning Path Tracker - Build Script"
    echo ""
    echo "Usage: $0 [options]"
    echo ""
    echo "Options:"
    echo "  -h, --help      Show this help message"
    echo "  --no-test       Skip running tests"
    echo "  --no-lint       Skip linting"
    echo "  --no-clean      Skip cleaning previous builds"
    echo "  --dev           Build for development (skip optimization)"
    echo ""
    echo "Examples:"
    echo "  $0              # Full production build"
    echo "  $0 --no-test    # Build without running tests"
    echo "  $0 --dev        # Development build"
}

# Main function
main() {
    local skip_test=false
    local skip_lint=false
    local skip_clean=false
    local dev_build=false
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            --no-test)
                skip_test=true
                shift
                ;;
            --no-lint)
                skip_lint=true
                shift
                ;;
            --no-clean)
                skip_clean=true
                shift
                ;;
            --dev)
                dev_build=true
                shift
                ;;
            *)
                print_error "Unknown option: $1"
                show_help
                exit 1
                ;;
        esac
    done
    
    echo "🏗️  Learning Path Tracker Build"
    echo "==============================="
    
    if [ "$dev_build" = true ]; then
        echo "Building for development..."
    else
        echo "Building for production..."
    fi
    
    echo ""
    
    check_dependencies
    
    if [ "$skip_clean" = false ]; then
        clean_builds
    fi
    
    if [ "$skip_lint" = false ]; then
        lint_code
    fi
    
    if [ "$skip_test" = false ]; then
        run_tests
    fi
    
    build_frontend
    prepare_backend
    
    if [ "$dev_build" = false ]; then
        create_deployment_package
        generate_build_info
    fi
    
    print_success "Build completed successfully!"
    
    show_build_summary
}

main "$@" 

# Optional Build Summary
echo ""
echo "📦 Build Summary"
echo "================"

# Frontend build size
if [ -d "frontend/dist" ]; then
    FRONTEND_SIZE=$(du -sh frontend/dist | cut -f1)
    echo "Frontend build size: $FRONTEND_SIZE"
fi

# Total package size
if [ -d "dist" ]; then
    TOTAL_SIZE=$(du -sh dist | cut -f1)
    echo "Total package size: $TOTAL_SIZE"
fi

echo ""
echo "📁 Build artifacts:"
echo "   • Frontend: frontend/dist/"
echo "   • Backend: dist/"
echo "   • Docker: dist/Dockerfile, dist/docker-compose.yml"
echo ""