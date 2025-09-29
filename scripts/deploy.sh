#!/bin/bash

# Learning Path Tracker - Deployment Script
# This script handles deployment to various environments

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

# Configuration
DEPLOY_ENV=""
DEPLOY_TARGET=""
DOCKER_REGISTRY=""
APP_NAME="learning-path-tracker"

# Check if build exists
check_build() {
    if [ ! -d "dist" ]; then
        print_error "Build not found. Run './scripts/build.sh' first."
        exit 1
    fi
    
    print_success "Build found"
}

# Create systemd service for Linux
create_systemd_service() {
    print_status "Creating systemd service..."
    
    SERVICE_FILE="/etc/systemd/system/$APP_NAME.service"
    
    sudo tee $SERVICE_FILE > /dev/null << EOF
[Unit]
Description=Learning Path Tracker Application
After=network.target

[Service]
Type=simple
User=www-data
WorkingDirectory=$(pwd)/dist
ExecStart=/usr/bin/npm start
Restart=always
RestartSec=10
Environment=NODE_ENV=production
Environment=PORT=5000

[Install]
WantedBy=multi-user.target
EOF

    sudo systemctl daemon-reload
    sudo systemctl enable $APP_NAME
    sudo systemctl start $APP_NAME
    
    print_success "Systemd service created and started"
}

# Setup directories
setup_directories() {
    print_status "Setting up directories..."
    
    mkdir -p logs
    mkdir -p database
    mkdir -p uploads
    
    print_success "Directories created"
}

# Deploy to local environment
deploy_local() {
    print_status "Deploying to local environment..."
    
    cd dist
    
    # Setup directories
    setup_directories
    
    # Install production dependencies for backend
    print_status "Installing backend dependencies..."
    cd backend
    npm install --production
    
    # Setup database
    print_status "Setting up database..."
    npm run db:generate
    npm run db:push
    
    # Seed database if needed
    if [ -f "prisma/seed.js" ]; then
        print_status "Seeding database..."
        npm run db:seed
    fi
    
    cd ..
    
    # Install frontend dependencies and build
    print_status "Building frontend..."
    cd frontend
    npm install
    npm run build
    cd ..
    
    # Start application
    print_status "Starting application..."
    
    # Create systemd service (Linux only)
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        create_systemd_service
    else
        # Start manually for other OS
        print_status "Starting server manually..."
        cd backend
        nohup npm start > ../logs/app.log 2>&1 &
        cd ..
    fi
    
    print_success "Application deployed locally"
    print_status "Backend running on: http://localhost:5000"
    print_status "Frontend assets built and ready"
    
    cd ..
}

# Deploy with Docker
deploy_docker() {
    print_status "Deploying with Docker..."
    
    # Check if Dockerfile exists
    if [ ! -f "Dockerfile" ]; then
        print_status "Creating Dockerfile..."
        create_dockerfile
    fi
    
    # Build Docker image
    print_status "Building Docker image..."
    docker build -t $APP_NAME:latest .
    
    # Stop existing container if running
    if docker ps -q -f name=$APP_NAME > /dev/null; then
        print_status "Stopping existing container..."
        docker stop $APP_NAME
        docker rm $APP_NAME
    fi
    
    # Create volumes for persistent data
    docker volume create ${APP_NAME}-db
    docker volume create ${APP_NAME}-logs
    
    # Run new container
    print_status "Starting new container..."
    docker run -d \
        --name $APP_NAME \
        --restart unless-stopped \
        -p 5000:5000 \
        -p 4173:4173 \
        -v ${APP_NAME}-db:/app/database \
        -v ${APP_NAME}-logs:/app/logs \
        -e NODE_ENV=production \
        -e PORT=5000 \
        $APP_NAME:latest
    
    print_success "Docker deployment completed"
    print_status "Container is running:"
    print_status "  - Backend: http://localhost:5000"
    print_status "  - Frontend: http://localhost:4173"
    print_status "Check container status: docker ps | grep $APP_NAME"
}

# Create Dockerfile if it doesn't exist
create_dockerfile() {
    cat > Dockerfile << 'EOF'
# Multi-stage build for Learning Path Tracker
FROM node:18-alpine AS builder

# Set working directory
WORKDIR /app

# Copy package files
COPY package*.json ./
COPY frontend/package*.json ./frontend/
COPY backend/package*.json ./backend/

# Install dependencies
RUN npm install
RUN cd frontend && npm install
RUN cd backend && npm install

# Copy source code
COPY . .

# Build frontend
RUN cd frontend && npm run build

# Build backend (if needed)
RUN cd backend && npm run build || echo "No build script found"

# Production stage
FROM node:18-alpine AS production

# Install system dependencies
RUN apk add --no-cache \
    sqlite \
    curl \
    bash

# Create app directory
WORKDIR /app

# Copy built application
COPY --from=builder /app/backend ./backend
COPY --from=builder /app/frontend/dist ./frontend/dist
COPY --from=builder /app/ai ./ai
COPY --from=builder /app/docs ./docs

# Install production dependencies
RUN cd backend && npm install --production

# Create directories
RUN mkdir -p database logs uploads

# Expose ports
EXPOSE 5000 4173

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:5000/health || exit 1

# Start script
COPY docker-start.sh /start.sh
RUN chmod +x /start.sh

CMD ["/start.sh"]
EOF

    # Create start script for Docker
    cat > docker-start.sh << 'EOF'
#!/bin/bash
set -e

echo "Starting Learning Path Tracker..."

# Setup database
cd /app/backend
npm run db:generate
npm run db:push

# Seed database if needed
if [ -f "prisma/seed.js" ]; then
    echo "Seeding database..."
    npm run db:seed
fi

# Start backend
echo "Starting backend server..."
npm start &

# Serve frontend (simple HTTP server)
echo "Starting frontend server..."
cd /app/frontend
npx http-server dist -p 4173 -c-1 --cors &

# Wait for any process to exit
wait -n

# Exit with status of process that exited first
exit $?
EOF

    print_success "Dockerfile created"
}

# Deploy with Docker Compose
deploy_docker_compose() {
    print_status "Deploying with Docker Compose..."
    
    # Check if docker-compose.yml exists
    if [ ! -f "docker-compose.yml" ]; then
        print_status "Creating docker-compose.yml..."
        create_docker_compose
    fi
    
    # Stop existing services
    print_status "Stopping existing services..."
    docker-compose down
    
    # Build and start services
    print_status "Building and starting services..."
    docker-compose up -d --build
    
    print_success "Docker Compose deployment completed"
    print_status "Services are running. Check with: docker-compose ps"
    print_status "View logs with: docker-compose logs -f"
}

# Create docker-compose.yml if it doesn't exist
create_docker_compose() {
    cat > docker-compose.yml << 'EOF'
version: '3.8'

services:
  app:
    build: .
    ports:
      - "5000:5000"
      - "4173:4173"
    volumes:
      - ./database:/app/database
      - ./logs:/app/logs
      - ./uploads:/app/uploads
    environment:
      - NODE_ENV=production
      - PORT=5000
      - DATABASE_URL=file:./database/prod.db
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:5000/health"]
      interval: 30s
      timeout: 10s
      retries: 3

  # Optional: Add Ollama service for AI features
  ollama:
    image: ollama/ollama:latest
    ports:
      - "11434:11434"
    volumes:
      - ollama_data:/root/.ollama
    restart: unless-stopped
    environment:
      - OLLAMA_HOST=0.0.0.0

  # Optional: Add reverse proxy
  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf
      - ./ssl:/etc/ssl
    depends_on:
      - app
    restart: unless-stopped

volumes:
  ollama_data:
EOF

    print_success "docker-compose.yml created"
}

# Deploy to VPS/Server
deploy_server() {
    local server_host="$1"
    local server_user="$2"
    local server_path="$3"
    
    if [ -z "$server_host" ] || [ -z "$server_user" ] || [ -z "$server_path" ]; then
        print_error "Server deployment requires host, user, and path"
        print_error "Usage: $0 server <host> <user> <path>"
        exit 1
    fi
    
    print_status "Deploying to server: $server_user@$server_host:$server_path"
    
    # Create deployment package
    print_status "Creating deployment package..."
    tar -czf deploy-package.tar.gz -C dist .
    
    # Upload to server
    print_status "Uploading to server..."
    scp deploy-package.tar.gz $server_user@$server_host:$server_path/
    
    # Deploy on server
    print_status "Deploying on server..."
    ssh $server_user@$server_host << EOF
        cd $server_path
        
        # Backup existing deployment
        if [ -d "current" ]; then
            mv current backup-\$(date +%Y%m%d-%H%M%S)
        fi
        
        # Extract new deployment
        mkdir -p current
        tar -xzf deploy-package.tar.gz -C current
        
        # Setup environment
        cd current
        
        # Backend setup
        cd backend
        npm install --production
        npm run db:generate
        npm run db:push
        
        # Seed database if needed
        if [ -f "prisma/seed.js" ]; then
            npm run db:seed
        fi
        
        cd ..
        
        # Frontend setup
        cd frontend
        npm install
        npm run build
        cd ..
        
        # Setup directories
        mkdir -p logs database uploads
        
        # Restart application (using PM2 if available)
        if command -v pm2 &> /dev/null; then
            pm2 restart $APP_NAME || pm2 start backend/server.js --name $APP_NAME
        else
            # Kill existing process
            pkill -f "node.*server.js" || true
            # Start new process
            cd backend
            nohup npm start > ../logs/app.log 2>&1 &
            cd ..
        fi
        
        # Cleanup
        rm ../deploy-package.tar.gz
EOF
    
    # Cleanup local files
    rm deploy-package.tar.gz
    
    print_success "Server deployment completed"
    print_status "Application should be running on the server"
}

# Deploy to cloud platforms
deploy_cloud() {
    local platform="$1"
    
    case $platform in
        "heroku")
            deploy_heroku
            ;;
        "railway")
            deploy_railway
            ;;
        "vercel")
            deploy_vercel
            ;;
        "digitalocean")
            deploy_digitalocean
            ;;
        "aws")
            deploy_aws
            ;;
        "gcp")
            deploy_gcp
            ;;
        *)
            print_error "Unsupported cloud platform: $platform"
            print_error "Supported platforms: heroku, railway, vercel, digitalocean, aws, gcp"
            exit 1
            ;;
    esac
}

# Deploy to Heroku
deploy_heroku() {
    print_status "Deploying to Heroku..."
    
    # Check if Heroku CLI is installed
    if ! command -v heroku &> /dev/null; then
        print_error "Heroku CLI not found. Install from https://devcenter.heroku.com/articles/heroku-cli"
        exit 1
    fi
    
    # Check if git repo exists
    if [ ! -d ".git" ]; then
        print_status "Initializing git repository..."
        git init
        git add .
        git commit -m "Initial commit"
    fi
    
    # Create Heroku app if needed
    if ! heroku apps:info $APP_NAME &> /dev/null; then
        print_status "Creating Heroku app..."
        heroku create $APP_NAME
    fi
    
    # Set environment variables
    print_status "Setting environment variables..."
    heroku config:set NODE_ENV=production
    heroku config:set NPM_CONFIG_PRODUCTION=false
    heroku config:set PORT=\$PORT
    
    # Add buildpacks
    heroku buildpacks:set heroku/nodejs
    
    # Create Procfile if it doesn't exist
    if [ ! -f "Procfile" ]; then
        echo "web: cd backend && npm start" > Procfile
        git add Procfile
        git commit -m "Add Procfile"
    fi
    
    # Deploy
    print_status "Deploying to Heroku..."
    git push heroku main
    
    print_success "Heroku deployment completed"
    heroku open
}

# Deploy to Railway
deploy_railway() {
    print_status "Deploying to Railway..."
    
    # Check if Railway CLI is installed
    if ! command -v railway &> /dev/null; then
        print_error "Railway CLI not found. Install from https://railway.app/cli"
        exit 1
    fi
    
    # Login if needed
    railway login
    
    # Create railway.json if it doesn't exist
    if [ ! -f "railway.json" ]; then
        cat > railway.json << 'EOF'
{
  "build": {
    "builder": "NIXPACKS"
  },
  "deploy": {
    "startCommand": "cd backend && npm start",
    "healthcheckPath": "/health"
  }
}
EOF
    fi
    
    # Deploy
    print_status "Deploying to Railway..."
    railway up
    
    print_success "Railway deployment completed"
}

# Deploy to Vercel (frontend only)
deploy_vercel() {
    print_status "Deploying frontend to Vercel..."
    
    # Check if Vercel CLI is installed
    if ! command -v vercel &> /dev/null; then
        print_error "Vercel CLI not found. Install with: npm install -g vercel"
        exit 1
    fi
    
    # Deploy frontend
    cd frontend
    
    # Create vercel.json if it doesn't exist
    if [ ! -f "vercel.json" ]; then
        cat > vercel.json << 'EOF'
{
  "version": 2,
  "builds": [
    {
      "src": "package.json",
      "use": "@vercel/static-build",
      "config": {
        "distDir": "dist"
      }
    }
  ],
  "routes": [
    {
      "src": "/(.*)",
      "dest": "/index.html"
    }
  ]
}
EOF
    fi
    
    vercel --prod
    cd ..
    
    print_success "Vercel deployment completed"
    print_warning "Note: Only frontend deployed to Vercel. Backend needs separate deployment."
}

# Deploy to DigitalOcean App Platform
deploy_digitalocean() {
    print_status "Deploying to DigitalOcean App Platform..."
    
    # Check if doctl is installed
    if ! command -v doctl &> /dev/null; then
        print_error "DigitalOcean CLI not found. Install from https://docs.digitalocean.com/reference/doctl/"
        exit 1
    fi
    
    # Create .do directory if it doesn't exist
    mkdir -p .do
    
    # Create app spec
    cat > .do/app.yaml << 'EOF'
name: learning-path-tracker
services:
- name: backend
  source_dir: /backend
  github:
    repo: your-username/learning-path-tracker
    branch: main
  run_command: npm start
  build_command: npm install && npm run db:generate
  environment_slug: node-js
  instance_count: 1
  instance_size_slug: basic-xxs
  envs:
  - key: NODE_ENV
    value: production
  - key: PORT
    value: "8080"
  - key: DATABASE_URL
    value: file:./database/prod.db
  http_port: 8080
  health_check:
    http_path: /health
  
- name: frontend
  source_dir: /frontend
  github:
    repo: your-username/learning-path-tracker
    branch: main
  build_command: npm install && npm run build
  run_command: npx http-server dist -p 8080 -c-1
  environment_slug: node-js
  instance_count: 1
  instance_size_slug: basic-xxs
  http_port: 8080
  
databases:
- name: db
  engine: PG
  version: "13"
  
static_sites:
- name: docs
  source_dir: /docs
  github:
    repo: your-username/learning-path-tracker
    branch: main
  build_command: echo "Static docs"
EOF
    
    # Deploy using doctl
    doctl apps create --spec .do/app.yaml
    
    print_success "DigitalOcean deployment completed"
    print_status "Check your app status with: doctl apps list"
}

# Deploy to AWS (using AWS CLI and basic setup)
deploy_aws() {
    print_status "Deploying to AWS..."
    
    # Check if AWS CLI is installed
    if ! command -v aws &> /dev/null; then
        print_error "AWS CLI not found. Install from https://aws.amazon.com/cli/"
        exit 1
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        print_error "AWS credentials not configured. Run 'aws configure'"
        exit 1
    fi
    
    print_status "Creating AWS deployment package..."
    
    # Create deployment package
    zip -r $APP_NAME-aws.zip dist/ -x "dist/node_modules/*"
    
    # Upload to S3 (assuming bucket exists)
    aws s3 cp $APP_NAME-aws.zip s3://$APP_NAME-deployments/
    
    print_success "AWS deployment package uploaded"
    print_status "Manual setup required for EC2/ECS/Lambda deployment"
    
    # Cleanup
    rm $APP_NAME-aws.zip
}

# Deploy to Google Cloud Platform
deploy_gcp() {
    print_status "Deploying to Google Cloud Platform..."
    
    # Check if gcloud CLI is installed
    if ! command -v gcloud &> /dev/null; then
        print_error "Google Cloud CLI not found. Install from https://cloud.google.com/sdk/"
        exit 1
    fi
    
    # Create app.yaml for App Engine
    cat > app.yaml << 'EOF'
runtime: nodejs18

env_variables:
  NODE_ENV: production
  PORT: 8080

automatic_scaling:
  min_instances: 1
  max_instances: 10

handlers:
- url: /static
  static_dir: frontend/dist
  
- url: /.*
  script: auto
  secure: always
EOF
    
    # Deploy to App Engine
    gcloud app deploy app.yaml --quiet
    
    print_success "Google Cloud Platform deployment completed"
    print_status "Your app is available at: $(gcloud app describe --format='value(defaultHostname)')"
}

# Health check function
health_check() {
    local url="$1"
    local max_attempts=30
    local attempt=1
    
    print_status "Performing health check on $url..."
    
    while [ $attempt -le $max_attempts ]; do
        if curl -f -s "$url/health" > /dev/null; then
            print_success "Health check passed"
            return 0
        fi
        
        print_status "Health check attempt $attempt/$max_attempts failed, retrying..."
        sleep 5
        ((attempt++))
    done
    
    print_error "Health check failed after $max_attempts attempts"
    return 1
}

# Rollback function
rollback() {
    local backup_dir="$1"
    
    if [ -z "$backup_dir" ]; then
        print_error "Backup directory not specified"
        exit 1
    fi
    
    if [ ! -d "$backup_dir" ]; then
        print_error "Backup directory does not exist: $backup_dir"
        exit 1
    fi
    
    print_status "Rolling back to $backup_dir..."
    
    # Stop current application
    if command -v pm2 &> /dev/null; then
        pm2 stop $APP_NAME || true
    else
        pkill -f "node.*server.js" || true
    fi
    
    # Restore backup
    rm -rf current
    cp -r "$backup_dir" current
    
    # Restart application
    cd current/backend
    if command -v pm2 &> /dev/null; then
        pm2 start server.js --name $APP_NAME
    else
        nohup npm start > ../logs/app.log 2>&1 &
    fi
    
    cd ../..
    
    print_success "Rollback completed"
}

# Show usage
usage() {
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  local                    - Deploy to local environment"
    echo "  docker                   - Deploy with Docker"
    echo "  docker-compose           - Deploy with Docker Compose"
    echo "  server <host> <user> <path> - Deploy to VPS/Server"
    echo "  cloud <platform>         - Deploy to cloud platform"
    echo "  health <url>             - Perform health check"
    echo "  rollback <backup_dir>    - Rollback to previous version"
    echo ""
    echo "Cloud platforms: heroku, railway, vercel, digitalocean, aws, gcp"
    echo ""
    echo "Examples:"
    echo "  $0 local"
    echo "  $0 docker"
    echo "  $0 server my-server.com user /var/www/app"
    echo "  $0 cloud heroku"
    echo "  $0 health http://localhost:5000"
    echo "  $0 rollback backup-20231201-120000"
}

# Main execution
main() {
    case "$1" in
        "local")
            check_build
            deploy_local
            ;;
        "docker")
            check_build
            deploy_docker
            ;;
        "docker-compose")
            check_build
            deploy_docker_compose
            ;;
        "server")
            check_build
            deploy_server "$2" "$3" "$4"
            ;;
        "cloud")
            check_build
            deploy_cloud "$2"
            ;;
        "health")
            health_check "$2"
            ;;
        "rollback")
            rollback "$2"
            ;;
        *)
            usage
            exit 1
            ;;
    esac
}

# Run main function with all arguments
main "$@"