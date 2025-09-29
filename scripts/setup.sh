#!/bin/bash

# Learning Path Tracker - Project Setup Script
# This script sets up the complete project structure and installs dependencies

set -e

echo "🚀 Setting up Learning Path Tracker..."

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Function to print colored output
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

# Check if Node.js is installed
check_node() {
    if ! command -v node &> /dev/null; then
        print_error "Node.js is not installed. Please install Node.js 18+ and try again."
        exit 1
    fi
    
    NODE_VERSION=$(node --version | cut -d'.' -f1 | cut -d'v' -f2)
    if [ "$NODE_VERSION" -lt 18 ]; then
        print_error "Node.js version 18+ is required. Current version: $(node --version)"
        exit 1
    fi
    
    print_success "Node.js $(node --version) is installed"
}

# Check if npm is installed
check_npm() {
    if ! command -v npm &> /dev/null; then
        print_error "npm is not installed. Please install npm and try again."
        exit 1
    fi
    print_success "npm $(npm --version) is installed"
}

# Create project directory structure
create_structure() {
    print_status "Creating project directory structure..."
    
    # Create main directories
    mkdir -p frontend/src/{components,utils,hooks,assets}
    mkdir -p frontend/public
    mkdir -p backend/src/{config,routes,controllers,services,utils,middleware}
    mkdir -p backend/prisma/migrations
    mkdir -p backend/database
    mkdir -p ai/{prompts,models,scripts}
    mkdir -p docs
    mkdir -p scripts
    mkdir -p .github/workflows
    
    print_success "Directory structure created"
}

# Create root package.json
create_root_package() {
    print_status "Creating root package.json..."
    
    cat > package.json << 'EOF'
{
  "name": "learning-path-tracker",
  "version": "1.0.0",
  "description": "AI-powered learning path tracker with progress monitoring",
  "main": "index.js",
  "scripts": {
    "dev": "concurrently \"npm run dev:backend\" \"npm run dev:frontend\"",
    "dev:frontend": "cd frontend && npm run dev",
    "dev:backend": "cd backend && npm run dev",
    "build": "cd frontend && npm run build",
    "start": "cd backend && npm start",
    "setup": "npm install && cd frontend && npm install && cd ../backend && npm install",
    "test": "npm run test:frontend && npm run test:backend",
    "test:frontend": "cd frontend && npm test",
    "test:backend": "cd backend && npm test"
  },
  "keywords": ["learning", "ai", "progress-tracking", "education"],
  "author": "Your Name",
  "license": "MIT",
  "devDependencies": {
    "concurrently": "^8.2.0"
  }
}
EOF
    
    print_success "Root package.json created"
}

# Create frontend package.json
create_frontend_package() {
    print_status "Creating frontend package.json..."
    
    cat > frontend/package.json << 'EOF'
{
  "name": "learning-path-tracker-frontend",
  "private": true,
  "version": "0.0.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "vite build",
    "lint": "eslint . --ext js,jsx --report-unused-disable-directives --max-warnings 0",
    "preview": "vite preview",
    "test": "vitest"
  },
  "dependencies": {
    "react": "^18.2.0",
    "react-dom": "^18.2.0",
    "react-router-dom": "^6.8.0",
    "axios": "^1.3.0",
    "recharts": "^2.5.0",
    "lucide-react": "^0.263.1",
    "date-fns": "^2.29.0",
    "clsx": "^1.2.1",
    "tailwind-merge": "^1.10.0"
  },
  "devDependencies": {
    "@types/react": "^18.0.28",
    "@types/react-dom": "^18.0.11",
    "@vitejs/plugin-react": "^4.0.0",
    "autoprefixer": "^10.4.14",
    "eslint": "^8.38.0",
    "eslint-plugin-react": "^7.32.2",
    "eslint-plugin-react-hooks": "^4.6.0",
    "eslint-plugin-react-refresh": "^0.3.4",
    "postcss": "^8.4.21",
    "tailwindcss": "^3.3.0",
    "vite": "^4.3.2",
    "vitest": "^0.30.0"
  }
}
EOF
    
    print_success "Frontend package.json created"
}

# Create backend package.json
create_backend_package() {
    print_status "Creating backend package.json..."
    
    cat > backend/package.json << 'EOF'
{
  "name": "learning-path-tracker-backend",
  "version": "1.0.0",
  "description": "Backend API for Learning Path Tracker",
  "main": "server.js",
  "type": "module",
  "scripts": {
    "dev": "nodemon server.js",
    "start": "node server.js",
    "test": "jest",
    "db:push": "prisma db push",
    "db:migrate": "prisma migrate dev",
    "db:generate": "prisma generate",
    "db:seed": "node prisma/seed.js",
    "db:studio": "prisma studio"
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
  },
  "devDependencies": {
    "nodemon": "^2.0.22",
    "jest": "^29.5.0",
    "supertest": "^6.3.3",
    "@types/jest": "^29.5.1"
  }
}
EOF
    
    print_success "Backend package.json created"
}

# Create .gitignore
create_gitignore() {
    print_status "Creating .gitignore..."
    
    cat > .gitignore << 'EOF'
# Dependencies
node_modules/
*/node_modules/

# Environment variables
.env
.env.local
.env.development.local
.env.test.local
.env.production.local

# Build outputs
dist/
build/
*/dist/
*/build/

# Database
*.db
*.db-journal
backend/database/dev.db

# Logs
npm-debug.log*
yarn-debug.log*
yarn-error.log*
lerna-debug.log*
*.log

# IDE
.vscode/
.idea/
*.swp
*.swo
*~

# OS
.DS_Store
Thumbs.db

# Temporary files
*.tmp
*.temp

# Coverage
coverage/
*.lcov

# Prisma
prisma/migrations/
!prisma/migrations/.gitkeep

# AI Models (if storing locally)
ai/models/*.bin
ai/models/*.gguf
EOF
    
    print_success ".gitignore created"
}

# Create environment files
create_env_files() {
    print_status "Creating environment files..."
    
    # Frontend .env
    cat > frontend/.env << 'EOF'
VITE_API_URL=http://localhost:5000
VITE_APP_NAME=Learning Path Tracker
VITE_APP_VERSION=1.0.0
EOF
    
    # Backend .env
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
    
    print_success "Environment files created"
}

# Install dependencies
install_dependencies() {
    print_status "Installing dependencies..."
    
    # Root dependencies
    print_status "Installing root dependencies..."
    npm install
    
    # Frontend dependencies
    print_status "Installing frontend dependencies..."
    cd frontend
    npm install
    cd ..
    
    # Backend dependencies
    print_status "Installing backend dependencies..."
    cd backend
    npm install
    cd ..
    
    print_success "All dependencies installed"
}

# Create basic README
create_readme() {
    print_status "Creating README.md..."
    
    cat > README.md << 'EOF'
# Learning Path Tracker

AI-powered learning path tracker with progress monitoring and intelligent suggestions.

## Features

- 📊 Track learning goals and progress
- 🤖 AI-powered suggestions and insights
- 📈 Visual progress charts and analytics
- 🎯 Goal setting and milestone tracking
- 📱 Responsive web interface

## Quick Start

```bash
# Setup the project
./scripts/setup.sh

# Start development servers
./scripts/dev.sh
```

## Project Structure

- `frontend/` - React + Vite frontend
- `backend/` - Node.js + Express API
- `ai/` - AI integration and prompts
- `docs/` - Documentation

## Requirements

- Node.js 18+
- npm 8+
- Ollama (for AI features)

## Documentation

- [Setup Guide](docs/SETUP.md)
- [API Documentation](docs/API.md)
- [Deployment Guide](docs/DEPLOYMENT.md)

## License

MIT
EOF
    
    print_success "README.md created"
}

# Main setup function
main() {
    echo "🎯 Learning Path Tracker Setup"
    echo "=============================="
    
    check_node
    check_npm
    create_structure
    create_root_package
    create_frontend_package
    create_backend_package
    create_gitignore
    create_env_files
    install_dependencies
    create_readme
    
    echo ""
    echo "✅ Setup completed successfully!"
    echo ""
    echo "Next steps:"
    echo "1. Review the .env files and update configuration"
    echo "2. Install Ollama for AI features: https://ollama.ai"
    echo "3. Run './scripts/dev.sh' to start development servers"
    echo "4. Visit http://localhost:5173 to see your app"
    echo ""
    echo "Happy coding! 🚀"
}

main "$@"