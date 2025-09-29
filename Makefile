# 5. MAKEFILE for easy commands
# ================================

# Makefile for Learning Path Tracker

.PHONY: help setup dev build test deploy clean

# Default target
help:
	@echo "Learning Path Tracker - Available Commands:"
	@echo ""
	@echo "  make setup        - Initial project setup"
	@echo "  make dev          - Start development environment"
	@echo "  make build        - Build for production"
	@echo "  make test         - Run all tests"
	@echo "  make deploy       - Deploy to production"
	@echo "  make monitor      - Monitor application"
	@echo "  make backup       - Create backup"
	@echo "  make clean        - Clean build artifacts"
	@echo "  make lint         - Lint code"
	@echo "  make security     - Run security checks"
	@echo ""

# Setup project
setup:
	@echo "Setting up Learning Path Tracker..."
	./scripts/setup.sh

# Start development
dev:
	@echo "Starting development environment..."
	./scripts/dev.sh

# Build for production
build:
	@echo "Building for production..."
	./scripts/build.sh

# Run tests
test:
	@echo "Running tests..."
	./scripts/test.sh all

# Deploy to production
deploy:
	@echo "Deploying to production..."
	./scripts/deploy.sh local

# Monitor application
monitor:
	@echo "Starting monitoring..."
	./scripts/monitor.sh check

# Create backup
backup:
	@echo "Creating backup..."
	./scripts/backup.sh all

# Clean build artifacts
clean:
	@echo "Cleaning build artifacts..."
	rm -rf frontend/dist
	rm -rf backend/dist
	rm -rf node_modules
	rm -rf frontend/node_modules
	rm -rf backend/node_modules
	rm -rf dist
	@echo "Clean completed"

# Lint code
lint:
	@echo "Linting code..."
	./scripts/test.sh lint

# Security check
security:
	@echo "Running security checks..."
	./scripts/test.sh security

# Install dependencies
install:
	@echo "Installing dependencies..."
	npm install
	cd frontend && npm install
	cd backend && npm install

# Database operations
db-generate:
	@echo "Generating database..."
	cd backend && npm run db:generate

db-migrate:
	@echo "Running database migrations..."
	cd backend && npm run db:migrate

db-seed:
	@echo "Seeding database..."
	cd backend && npm run db:seed

# Docker operations
docker-build:
	@echo "Building Docker image..."
	docker build -t learning-path-tracker .

docker-run:
	@echo "Running Docker container..."
	docker run -p 5000:5000 -p 4173:4173 learning-path-tracker

docker-compose-up:
	@echo "Starting with Docker Compose..."
	docker-compose up -d

docker-compose-down:
	@echo "Stopping Docker Compose..."
	docker-compose down