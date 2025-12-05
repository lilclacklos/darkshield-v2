#!/bin/bash

# DarkShield Kubernetes Management Script

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default environment
ENVIRONMENT=${ENVIRONMENT:-staging}
NAMESPACE="darkshield-${ENVIRONMENT}"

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

# Check if kubectl is installed
check_kubectl() {
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl is not installed. Please install kubectl first."
        exit 1
    fi
    
    if ! kubectl cluster-info &> /dev/null; then
        print_error "Cannot connect to Kubernetes cluster. Please check your kubeconfig."
        exit 1
    fi
    
    print_success "kubectl is installed and connected to cluster"
}

# Check if Helm is installed
check_helm() {
    if ! command -v helm &> /dev/null; then
        print_error "Helm is not installed. Please install Helm first."
        exit 1
    fi
    
    print_success "Helm is installed"
}

# Validate Kubernetes manifests
validate_manifests() {
    print_status "Validating Kubernetes manifests..."
    
    # Install kubeval if not present
    if ! command -v kubeval &> /dev/null; then
        print_status "Installing kubeval..."
        wget https://github.com/instrumenta/kubeval/releases/latest/download/kubeval-linux-amd64.tar.gz
        tar xf kubeval-linux-amd64.tar.gz
        sudo mv kubeval /usr/local/bin
        rm kubeval-linux-amd64.tar.gz
    fi
    
    # Validate all manifests
    for file in deployments/k8s/*.yaml; do
        print_status "Validating $file"
        kubeval "$file" --strict
    done
    
    print_success "All manifests validated successfully"
}

# Deploy using manifests
deploy_manifests() {
    print_status "Deploying to ${ENVIRONMENT} using manifests..."
    
    # Create namespace if it doesn't exist
    kubectl create namespace ${NAMESPACE} --dry-run=client -o yaml | kubectl apply -f -
    
    # Apply manifests in order
    kubectl apply -f deployments/k8s/namespace.yaml -n ${NAMESPACE}
    kubectl apply -f deployments/k8s/postgres.yaml -n ${NAMESPACE}
    kubectl apply -f deployments/k8s/redis.yaml -n ${NAMESPACE}
    kubectl apply -f deployments/k8s/minio.yaml -n ${NAMESPACE}
    kubectl apply -f deployments/k8s/backend.yaml -n ${NAMESPACE}
    kubectl apply -f deployments/k8s/proxy.yaml -n ${NAMESPACE}
    kubectl apply -f deployments/k8s/network-policy.yaml -n ${NAMESPACE}
    
    print_success "Deployment completed using manifests"
}

# Deploy using Helm
deploy_helm() {
    print_status "Deploying to ${ENVIRONMENT} using Helm..."
    
    cd deployments/helm
    
    # Create namespace if it doesn't exist
    kubectl create namespace ${NAMESPACE} --dry-run=client -o yaml | kubectl apply -f -
    
    # Deploy using Helm
    helm upgrade --install darkshield . \
        --namespace ${NAMESPACE} \
        --set global.imageRegistry=ghcr.io/darkshield \
        --set images.backend.tag=latest \
        --set images.proxy.tag=latest \
        --values values-${ENVIRONMENT}.yaml \
        --wait --timeout=10m
    
    print_success "Deployment completed using Helm"
}

# Get deployment status
get_status() {
    print_status "Getting deployment status for ${ENVIRONMENT}..."
    
    echo "=== Namespace ==="
    kubectl get namespace ${NAMESPACE}
    
    echo -e "\n=== Pods ==="
    kubectl get pods -n ${NAMESPACE} -o wide
    
    echo -e "\n=== Services ==="
    kubectl get services -n ${NAMESPACE}
    
    echo -e "\n=== Deployments ==="
    kubectl get deployments -n ${NAMESPACE}
    
    echo -e "\n=== StatefulSets ==="
    kubectl get statefulsets -n ${NAMESPACE}
    
    echo -e "\n=== Persistent Volume Claims ==="
    kubectl get pvc -n ${NAMESPACE}
    
    echo -e "\n=== Network Policies ==="
    kubectl get networkpolicies -n ${NAMESPACE}
}

# Get logs
get_logs() {
    local service=${1:-backend}
    print_status "Getting logs for ${service} in ${ENVIRONMENT}..."
    
    kubectl logs -n ${NAMESPACE} -l app=${service} --tail=100 -f
}

# Port forward service
port_forward() {
    local service=${1:-backend}
    local local_port=${2:-8080}
    local remote_port=${3:-8080}
    
    print_status "Port forwarding ${service} to localhost:${local_port}..."
    
    kubectl port-forward -n ${NAMESPACE} service/${service}-service ${local_port}:${remote_port}
}

# Scale deployment
scale_deployment() {
    local service=${1:-backend}
    local replicas=${2:-3}
    
    print_status "Scaling ${service} to ${replicas} replicas..."
    
    kubectl scale deployment ${service} -n ${NAMESPACE} --replicas=${replicas}
    
    print_success "Scaling initiated for ${service}"
}

# Run tests in cluster
run_tests() {
    print_status "Running tests in ${ENVIRONMENT}..."
    
    # Run backend tests
    kubectl exec -n ${NAMESPACE} deployment/backend -- cargo test
    
    print_success "Tests completed"
}

# Cleanup deployment
cleanup() {
    print_status "Cleaning up ${ENVIRONMENT} deployment..."
    
    # Using Helm
    if command -v helm &> /dev/null; then
        helm uninstall darkshield -n ${NAMESPACE} || true
    fi
    
    # Using kubectl
    kubectl delete namespace ${NAMESPACE} --ignore-not-found=true
    
    print_success "Cleanup completed"
}

# Show usage
usage() {
    echo "DarkShield Kubernetes Management Script"
    echo
    echo "Usage: $0 [COMMAND] [OPTIONS]"
    echo
    echo "Environment Variables:"
    echo "  ENVIRONMENT    Target environment (staging|production) [default: staging]"
    echo
    echo "Commands:"
    echo "  validate       Validate Kubernetes manifests"
    echo "  deploy-manifests Deploy using raw manifests"
    echo "  deploy-helm    Deploy using Helm chart"
    echo "  status         Show deployment status"
    echo "  logs [service] Show logs for service (default: backend)"
    echo "  port-forward [service] [local-port] [remote-port]"
    echo "  scale [service] [replicas] Scale deployment"
    echo "  test           Run tests in cluster"
    echo "  cleanup        Clean up deployment"
    echo "  help           Show this help message"
    echo
    echo "Examples:"
    echo "  ENVIRONMENT=production $0 deploy-helm"
    echo "  $0 logs backend"
    echo "  $0 port-forward backend 8080 8080"
    echo "  $0 scale backend 5"
}

# Main script logic
case "${1:-help}" in
    validate)
        check_kubectl
        validate_manifests
        ;;
    deploy-manifests)
        check_kubectl
        deploy_manifests
        ;;
    deploy-helm)
        check_kubectl
        check_helm
        deploy_helm
        ;;
    status)
        check_kubectl
        get_status
        ;;
    logs)
        check_kubectl
        get_logs "$2"
        ;;
    port-forward)
        check_kubectl
        port_forward "$2" "$3" "$4"
        ;;
    scale)
        check_kubectl
        scale_deployment "$2" "$3"
        ;;
    test)
        check_kubectl
        run_tests
        ;;
    cleanup)
        check_kubectl
        cleanup
        ;;
    help|*)
        usage
        ;;
esac