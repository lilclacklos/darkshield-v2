# DarkShield DevOps Makefile

.PHONY: help setup start stop restart up down logs health clean test lint audit check run fmt docker-build docker-push k8s-validate k8s-deploy k8s-status k8s-logs k8s-cleanup dev-setup dev-start dev-stop dev-restart dev-logs dev-health dev-clean ci-test ci-build ci-deploy quick-start build check test-crypto psql logs-postgres logs-minio

# Default target
help:
    @echo "DarkShield DevOps Commands"
    @echo ""
    @echo "Local Development:"
    @echo "  setup      - Setup development environment"
    @echo "  start      - Start development stack (alias: up)"
    @echo "  stop       - Stop development stack (alias: down)"
    @echo "  restart    - Restart development stack"
    @echo "  logs       - Show logs for all services"
    @echo "  health     - Run health check"
    @echo "  clean      - Clean up containers and volumes"
    @echo ""
    @echo "Building:"
    @echo "  build      - Build the project"
    @echo "  check      - Run cargo check"
    @echo ""
    @echo "Testing and Linting:"
    @echo "  test       - Run all tests"
    @echo "  test-crypto - Run crypto tests"
    @echo "  lint       - Run all linters"
    @echo "  audit      - Run security audits"
    @echo "  fmt        - Format code"
    @echo ""
    @echo "Running:"
    @echo "  run        - Run the server"
    @echo "  psql       - Connect to PostgreSQL"
    @echo ""
    @echo "Docker:"
    @echo "  docker-build - Build all Docker images"
    @echo "  docker-push  - Push Docker images to registry"
    @echo ""
    @echo "Kubernetes:"
    @echo "  k8s-validate - Validate Kubernetes manifests"
    @echo "  k8s-deploy   - Deploy to Kubernetes"
    @echo "  k8s-status   - Show deployment status"
    @echo "  k8s-logs     - Show Kubernetes logs"
    @echo "  k8s-cleanup  - Clean up Kubernetes deployment"

# Local Development
setup:
    @./scripts/dev-env.sh setup

start:
    @./scripts/dev-env.sh start

stop:
    @./scripts/dev-env.sh stop

up: start

down: stop

restart:
    @./scripts/dev-env.sh restart

logs:
    @./scripts/dev-env.sh logs

logs-postgres:
    docker-compose logs -f postgres

logs-minio:
    docker-compose logs -f minio

health:
    @./scripts/dev-env.sh health

clean:
    @./scripts/dev-env.sh clean

# Building
build:
    cargo build

check:
    cargo check

# Testing and Linting
test:
    @echo "Running backend tests..."
    @if [ -d "backend" ]; then cd backend && cargo test; fi
    @echo "Running frontend tests..."
    @if [ -d "frontend" ]; then cd frontend && flutter test; fi
    cargo test

test-crypto:
    cargo test -p darkshield-crypto

fmt:
    cargo fmt --all

lint:
    @echo "Running backend linters..."
    @if [ -d "backend" ]; then cd backend && cargo fmt -- --check && cargo clippy -- -D warnings; fi
    @echo "Running frontend linters..."
    @if [ -d "frontend" ]; then cd frontend && flutter analyze; fi
    cargo clippy --all-targets --all-features -- -D warnings

audit:
    @echo "Running security audits..."
    cargo audit
    @if command -v trivy &> /dev/null; then trivy fs .; fi

# Running
run:
    cargo run -p darkshield-server

psql:
    docker exec -it darkshield-postgres psql -U darkshield -d darkshield

# Docker
docker-build:
    @echo "Building Docker images..."
    @docker build -f deployments/docker/Dockerfile.backend -t darkshield/backend:latest .
    @docker build -f deployments/docker/Dockerfile.proxy -t darkshield/proxy:latest deployments/docker

docker-push:
    @echo "Pushing Docker images..."
    @docker push darkshield/backend:latest
    @docker push darkshield/proxy:latest

# Kubernetes
k8s-validate:
    @./scripts/k8s-manage.sh validate

k8s-deploy:
    @./scripts/k8s-manage.sh deploy-helm

k8s-status:
    @./scripts/k8s-manage.sh status

k8s-logs:
    @./scripts/k8s-manage.sh logs

k8s-cleanup:
    @./scripts/k8s-manage.sh cleanup

# Development shortcuts
dev-setup: setup
dev-start: start
dev-stop: stop
dev-restart: restart
dev-logs: logs
dev-health: health
dev-clean: clean

# CI/CD shortcuts
ci-test: test lint audit
ci-build: docker-build
ci-deploy: k8s-deploy

# Quick start for new developers
quick-start: setup start
    @echo "DarkShield development stack is ready!"
    @echo "Backend API: http://localhost:8080"
    @echo "MinIO Console: http://localhost:9001"
    @echo "Run 'make health' to check service status"
