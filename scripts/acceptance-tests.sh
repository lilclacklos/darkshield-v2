#!/bin/bash

# DarkShield Infrastructure Acceptance Tests
# Validates that all requirements from the DevOps ticket are met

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

# Test results
TESTS_PASSED=0
TESTS_FAILED=0

# Track test results
test_feature() {
    local requirement="$1"
    local test_command="$2"
    
    print_status "Testing: $requirement"
    
    if eval "$test_command" > /dev/null 2>&1; then
        print_success "✓ PASS: $requirement"
        ((TESTS_PASSED++))
        return 0
    else
        print_error "✗ FAIL: $requirement"
        ((TESTS_FAILED++))
        return 1
    fi
}

print_status "DarkShield Infrastructure Acceptance Tests"
print_status "========================================="
print_status "Testing requirements from DevOps ticket"
echo ""

# Requirement 1: Dockerfiles for Rust backend (multi-stage build)
print_status "=== Docker Configuration Tests ==="
test_feature "Multi-stage Rust backend Dockerfile exists" "grep -q 'FROM rust:.*as builder' deployments/docker/Dockerfile.backend"
test_feature "Backend Dockerfile uses minimal runtime image" "grep -q 'FROM debian:bookworm-slim' deployments/docker/Dockerfile.backend"
test_feature "Backend Dockerfile runs as non-root user" "grep -q 'USER darkshield' deployments/docker/Dockerfile.backend"
test_feature "QUIC proxy Dockerfile exists" "test -f deployments/docker/Dockerfile.proxy"

# Requirement 2: docker-compose configuration
print_status "=== Docker Compose Tests ==="
test_feature "docker-compose.yml exists" "test -f deployments/docker-compose.yml"
test_feature "docker-compose includes backend service" "grep -q 'backend:' deployments/docker-compose.yml"
test_feature "docker-compose includes PostgreSQL" "grep -q 'postgres:' deployments/docker-compose.yml"
test_feature "docker-compose includes MinIO" "grep -q 'minio:' deployments/docker-compose.yml"
test_feature "docker-compose includes QUIC proxy" "grep -q 'proxy:' deployments/docker-compose.yml"
test_feature "docker-compose has health checks" "grep -q 'healthcheck:' deployments/docker-compose.yml"
test_feature "docker-compose has persistent volumes" "grep -q 'volumes:' deployments/docker-compose.yml"

# Test docker-compose configuration validity
if command -v docker-compose &> /dev/null; then
    test_feature "docker-compose configuration is valid" "docker-compose -f deployments/docker-compose.yml config"
elif command -v docker &> /dev/null; then
    test_feature "docker-compose configuration is valid" "docker compose -f deployments/docker-compose.yml config"
fi

# Requirement 3: Kubernetes manifests
print_status "=== Kubernetes Manifest Tests ==="
test_feature "Kubernetes manifests directory exists" "test -d deployments/k8s"
test_feature "Namespace manifest exists" "test -f deployments/k8s/namespace.yaml"
test_feature "Backend deployment exists" "grep -q 'kind: Deployment' deployments/k8s/backend.yaml"
test_feature "PostgreSQL StatefulSet exists" "grep -q 'kind: StatefulSet' deployments/k8s/postgres.yaml"
test_feature "MinIO StatefulSet exists" "grep -q 'kind: StatefulSet' deployments/k8s/minio.yaml"
test_feature "Services are defined" "grep -q 'kind: Service' deployments/k8s/*.yaml"
test_feature "ConfigMaps exist" "grep -q 'kind: ConfigMap' deployments/k8s/namespace.yaml"
test_feature "Secrets are configured" "grep -q 'kind: Secret' deployments/k8s/namespace.yaml"

# Requirement 4: Network policies for zero-trust
print_status "=== Network Policy Tests ==="
test_feature "Network policies exist" "test -f deployments/k8s/network-policy.yaml"
test_feature "Network policy has default deny" "grep -q 'policyTypes:.*Ingress.*Egress' deployments/k8s/network-policy.yaml"
test_feature "Network policy allows specific traffic" "grep -q 'from:' deployments/k8s/network-policy.yaml"
test_feature "Zero-trust labels are used" "grep -q 'security.zerotrust.com' deployments/k8s/*.yaml"

# Requirement 5: Helm chart scaffolding
print_status "=== Helm Chart Tests ==="
test_feature "Helm chart exists" "test -f deployments/helm/Chart.yaml"
test_feature "Helm values file exists" "test -f deployments/helm/values.yaml"
test_feature "Helm templates directory exists" "test -d deployments/helm/templates"
test_feature "Helm helpers exist" "test -f deployments/helm/templates/_helpers.tpl"
test_feature "Helm chart has proper metadata" "grep -q 'apiVersion: v2' deployments/helm/Chart.yaml"

# Validate Helm chart if available
if command -v helm &> /dev/null; then
    test_feature "Helm chart is valid" "helm lint deployments/helm"
fi

# Requirement 6: GitHub Actions workflows
print_status "=== GitHub Actions Tests ==="
test_feature "Rust CI workflow exists" "test -f .github/workflows/rust-ci.yml"
test_feature "Flutter CI workflow exists" "test -f .github/workflows/flutter-ci.yml"
test_feature "Docker build workflow exists" "test -f .github/workflows/docker-build.yml"
test_feature "K8s deployment workflow exists" "test -f .github/workflows/k8s-deploy.yml"

# Test Rust CI specific requirements
test_feature "Rust workflow includes fmt check" "grep -q 'cargo fmt' .github/workflows/rust-ci.yml"
test_feature "Rust workflow includes clippy" "grep -q 'cargo clippy' .github/workflows/rust-ci.yml"
test_feature "Rust workflow includes tests" "grep -q 'cargo test' .github/workflows/rust-ci.yml"
test_feature "Rust workflow includes cargo-audit" "grep -q 'cargo audit' .github/workflows/rust-ci.yml"

# Test Flutter CI specific requirements
test_feature "Flutter workflow includes analyze" "grep -q 'flutter analyze' .github/workflows/flutter-ci.yml"
test_feature "Flutter workflow includes tests" "grep -q 'flutter test' .github/workflows/flutter-ci.yml"
test_feature "Flutter workflow includes build" "grep -q 'flutter build' .github/workflows/flutter-ci.yml"

# Test container build workflow
test_feature "Docker workflow builds backend image" "grep -q 'Dockerfile.backend' .github/workflows/docker-build.yml"
test_feature "Docker workflow pushes to registry" "grep -q 'docker.*push' .github/workflows/docker-build.yml"
test_feature "Docker workflow includes multi-arch" "grep -q 'platforms:' .github/workflows/docker-build.yml"

# Test K8s deployment workflow
test_feature "K8s workflow validates manifests" "grep -q 'kubeval\\|kubectl.*dry-run' .github/workflows/k8s-deploy.yml"
test_feature "K8s workflow includes Helm lint" "grep -q 'helm lint' .github/workflows/k8s-deploy.yml"

# Requirement 7: SAST/security scanning
print_status "=== Security Scanning Tests ==="
test_feature "Trivy scanning in Docker workflow" "grep -q 'trivy' .github/workflows/docker-build.yml"
test_feature "Trivy scanning in Rust workflow" "grep -q 'trivy' .github/workflows/rust-ci.yml"
test_feature "Trivy scanning in Flutter workflow" "grep -q 'trivy' .github/workflows/flutter-ci.yml"
test_feature "Security audit for Rust dependencies" "grep -q 'cargo audit' .github/workflows/rust-ci.yml"

# Requirement 8: Documentation
print_status "=== Documentation Tests ==="
test_feature "DevOps documentation exists" "test -f docs/devops-infrastructure.md"
test_feature "Deployment guide exists" "test -f deployments/README.md"
test_feature "Environment template exists" "test -f deployments/.env.example"
test_feature "Database initialization script exists" "test -f deployments/init-scripts/01-init-database.sql"

# Test documentation content
test_feature "Documentation covers environment variables" "grep -q 'Environment Variables' docs/devops-infrastructure.md"
test_feature "Documentation covers secret management" "grep -q 'secret management' docs/devops-infrastructure.md"
test_feature "Documentation covers local development" "grep -q 'Local Development' docs/devops-infrastructure.md"
test_feature "Documentation covers Kubernetes deployment" "grep -q 'Kubernetes' docs/devops-infrastructure.md"

# Requirement 9: Utility scripts
print_status "=== Utility Scripts Tests ==="
test_feature "Development environment script exists" "test -f scripts/dev-env.sh"
test_feature "Kubernetes management script exists" "test -f scripts/k8s-manage.sh"
test_feature "Makefile exists" "test -f Makefile"

# Test script functionality
test_feature "Dev script is executable" "test -x scripts/dev-env.sh"
test_feature "K8s script is executable" "test -x scripts/k8s-manage.sh"
test_feature "Dev script has setup command" "grep -q 'setup' scripts/dev-env.sh"
test_feature "Dev script has start command" "grep -q 'start' scripts/dev-env.sh"
test_feature "Makefile has quick-start target" "grep -q 'quick-start:' Makefile"

# Requirement 10: docker-compose up functionality
print_status "=== Docker Compose Functionality Tests ==="
test_feature "Environment template has required variables" "grep -q 'POSTGRES_PASSWORD' deployments/.env.example"
test_feature "Environment template has security variables" "grep -q 'JWT_SECRET' deployments/.env.example"
test_feature "Environment template has storage variables" "grep -q 'MINIO_' deployments/.env.example"

# Test GitHub Actions workflow syntax
if command -v act &> /dev/null; then
    test_feature "GitHub Actions workflows have valid syntax" "act -l"
fi

# Test Kubernetes manifest syntax (if kubectl available)
if command -v kubectl &> /dev/null; then
    test_feature "Kubernetes manifests have valid syntax" "kubectl apply --dry-run=client -f deployments/k8s/"
fi

echo ""
print_status "========================================="
print_status "Acceptance Test Summary:"
print_status "========================================="

if [ $TESTS_FAILED -eq 0 ]; then
    print_success "✓ ALL $TESTS_PASSED ACCEPTANCE TESTS PASSED!"
    print_success "✓ DarkShield DevOps infrastructure meets all requirements"
    echo ""
    print_status "Next Steps:"
    echo "1. Run 'make quick-start' to test local development"
    echo "2. Configure secrets in deployments/.env"
    echo "3. Run 'docker compose up' to verify stack starts"
    echo "4. Test 'kubectl apply --dry-run=client -f deployments/k8s/' for K8s manifests"
    echo "5. Run 'act -l' to verify CI workflows"
    exit 0
else
    print_error "✗ $TESTS_FAILED acceptance tests failed out of $((TESTS_PASSED + TESTS_FAILED))"
    print_error "Please address failing tests before proceeding"
    exit 1
fi