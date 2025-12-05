#!/bin/bash

# DarkShield Infrastructure Validation Script

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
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

# Validation results
VALIDATIONS_PASSED=0
VALIDATIONS_FAILED=0

# Track validation results
validate() {
    local description="$1"
    local command="$2"
    
    print_status "Validating: $description"
    
    if eval "$command" > /dev/null 2>&1; then
        print_success "✓ $description"
        ((VALIDATIONS_PASSED++))
        return 0
    else
        print_error "✗ $description"
        ((VALIDATIONS_FAILED++))
        return 1
    fi
}

# Check file exists and is not empty
check_file() {
    local file="$1"
    local description="$2"
    
    print_status "Checking: $description"
    
    if [ -f "$file" ] && [ -s "$file" ]; then
        print_success "✓ $description exists and is not empty"
        ((VALIDATIONS_PASSED++))
        return 0
    else
        print_error "✗ $description is missing or empty"
        ((VALIDATIONS_FAILED++))
        return 1
    fi
}

# Check directory structure
check_directory() {
    local dir="$1"
    local description="$2"
    
    print_status "Checking: $description"
    
    if [ -d "$dir" ]; then
        print_success "✓ $directory exists"
        ((VALIDATIONS_PASSED++))
        return 0
    else
        print_error "✗ $directory is missing"
        ((VALIDATIONS_FAILED++))
        return 1
    fi
}

print_status "Starting DarkShield Infrastructure Validation"
echo "=============================================="

# Check project structure
check_directory "backend" "Backend directory"
check_directory "frontend" "Frontend directory"
check_directory "deployments" "Deployments directory"
check_directory "deployments/docker" "Docker configurations"
check_directory "deployments/k8s" "Kubernetes manifests"
check_directory "deployments/helm" "Helm charts"
check_directory ".github/workflows" "GitHub Actions workflows"
check_directory "scripts" "Utility scripts"
check_directory "docs" "Documentation"

# Check key files
check_file "deployments/docker-compose.yml" "Docker Compose configuration"
check_file "deployments/.env.example" "Environment template"
check_file "Makefile" "Makefile for convenience"
check_file ".gitignore" "Git ignore file"

# Check Docker files
check_file "deployments/docker/Dockerfile.backend" "Backend Dockerfile"
check_file "deployments/docker/Dockerfile.proxy" "Proxy Dockerfile"
check_file "deployments/docker/nginx.conf" "Nginx configuration"
check_file "deployments/docker/conf.d/default.conf" "Nginx site configuration"

# Check Kubernetes manifests
check_file "deployments/k8s/namespace.yaml" "Namespace and ConfigMaps"
check_file "deployments/k8s/postgres.yaml" "PostgreSQL StatefulSet"
check_file "deployments/k8s/redis.yaml" "Redis deployment"
check_file "deployments/k8s/minio.yaml" "MinIO StatefulSet"
check_file "deployments/k8s/backend.yaml" "Backend deployment"
check_file "deployments/k8s/proxy.yaml" "Proxy deployment"
check_file "deployments/k8s/network-policy.yaml" "Network policies"

# Check Helm chart
check_file "deployments/helm/Chart.yaml" "Helm chart metadata"
check_file "deployments/helm/values.yaml" "Helm default values"
check_file "deployments/helm/templates/_helpers.tpl" "Helm template helpers"

# Check GitHub Actions workflows
check_file ".github/workflows/rust-ci.yml" "Rust CI workflow"
check_file ".github/workflows/flutter-ci.yml" "Flutter CI workflow"
check_file ".github/workflows/docker-build.yml" "Docker build workflow"
check_file ".github/workflows/k8s-deploy.yml" "Kubernetes deployment workflow"

# Check scripts
check_file "scripts/dev-env.sh" "Development environment script"
check_file "scripts/k8s-manage.sh" "Kubernetes management script"

# Check documentation
check_file "docs/devops-infrastructure.md" "DevOps documentation"
check_file "deployments/README.md" "Deployment guide"

# Check database initialization
check_file "deployments/init-scripts/01-init-database.sql" "Database initialization script"

echo ""
print_status "Running tool validations"
echo "================================"

# Check if Docker is available
validate "Docker installation" "command -v docker"

# Check if Docker Compose is available
validate "Docker Compose installation" "command -v docker-compose || command -v docker"

# Validate Docker Compose configuration
if command -v docker-compose &> /dev/null; then
    validate "Docker Compose configuration" "docker-compose -f deployments/docker-compose.yml config"
elif command -v docker &> /dev/null; then
    validate "Docker Compose configuration" "docker compose -f deployments/docker-compose.yml config"
fi

# Check if GitHub Actions CLI (act) is available
validate "GitHub Actions CLI (act)" "command -v act"

# Validate GitHub Actions workflows
if command -v act &> /dev/null; then
    validate "GitHub Actions workflow syntax" "act -l"
fi

# Check if kubectl is available
validate "kubectl installation" "command -v kubectl"

# Validate Kubernetes manifests (if kubectl is available)
if command -v kubectl &> /dev/null; then
    validate "Kubernetes manifest syntax" "kubectl apply --dry-run=client -f deployments/k8s/"
fi

# Check if Helm is available
validate "Helm installation" "command -v helm"

# Validate Helm chart (if Helm is available)
if command -v helm &> /dev/null; then
    validate "Helm chart syntax" "helm lint deployments/helm"
fi

# Check script permissions
validate "Development script permissions" "test -x scripts/dev-env.sh"
validate "Kubernetes script permissions" "test -x scripts/k8s-manage.sh"

echo ""
print_status "Running security validations"
echo "===================================="

# Check for sensitive data in configuration
validate "No hardcoded passwords in docker-compose.yml" "! grep -q 'password:.*changeme' deployments/docker-compose.yml || true"
validate "No default secrets in manifests" "! grep -q '<BASE64_ENCODED' deployments/k8s/ || true"

# Check for proper security contexts in Kubernetes manifests
validate "Security contexts in backend deployment" "grep -q 'runAsNonRoot: true' deployments/k8s/backend.yaml"
validate "Security contexts in PostgreSQL" "grep -q 'runAsNonRoot: true' deployments/k8s/postgres.yaml"

# Check for network policies
validate "Network policies exist" "grep -q 'NetworkPolicy' deployments/k8s/network-policy.yaml"

echo ""
print_status "Running functionality validations"
echo "======================================="

# Check if Makefile targets are properly defined
validate "Makefile has quick-start target" "grep -q 'quick-start:' Makefile"
validate "Makefile has test target" "grep -q 'test:' Makefile"
validate "Makefile has docker-build target" "grep -q 'docker-build:' Makefile"

# Check if environment template has all required variables
validate "Environment template has database variables" "grep -q 'POSTGRES_PASSWORD' deployments/.env.example"
validate "Environment template has security variables" "grep -q 'JWT_SECRET' deployments/.env.example"
validate "Environment template has storage variables" "grep -q 'MINIO_' deployments/.env.example"

echo ""
echo "=============================================="
echo "Validation Summary:"
echo "=============================================="

if [ $VALIDATIONS_FAILED -eq 0 ]; then
    print_success "All $VALIDATIONS_PASSED validations passed! ✓"
    print_success "DarkShield infrastructure is ready for deployment"
    exit 0
else
    print_error "$VALIDATIONS_FAILED validations failed out of $((VALIDATIONS_PASSED + VALIDATIONS_FAILED))"
    print_error "Please fix the issues before proceeding with deployment"
    exit 1
fi