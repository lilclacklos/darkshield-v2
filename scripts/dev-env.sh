#!/bin/bash

# DarkShield Development Environment Setup Script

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

# Check if Docker is installed
check_docker() {
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed. Please install Docker first."
        exit 1
    fi
    
    if ! docker info &> /dev/null; then
        print_error "Docker daemon is not running. Please start Docker."
        exit 1
    fi
    
    print_success "Docker is installed and running"
}

# Check if Docker Compose is installed
check_docker_compose() {
    if ! command -v docker-compose &> /dev/null; then
        print_error "Docker Compose is not installed. Please install Docker Compose first."
        exit 1
    fi
    
    print_success "Docker Compose is installed"
}

# Create environment file if it doesn't exist
setup_env() {
    if [ ! -f "deployments/.env" ]; then
        print_status "Creating .env file from template..."
        cp deployments/.env.example deployments/.env
        print_warning "Please edit deployments/.env with your actual configuration values"
    else
        print_status ".env file already exists"
    fi
}

# Generate SSL certificates for local development
generate_ssl() {
    print_status "Generating SSL certificates for local development..."
    
    mkdir -p deployments/ssl
    
    if [ ! -f "deployments/ssl/cert.pem" ] || [ ! -f "deployments/ssl/key.pem" ]; then
        openssl req -x509 -newkey rsa:4096 -keyout deployments/ssl/key.pem -out deployments/ssl/cert.pem -days 365 -nodes \
            -subj "/C=US/ST=CA/L=San Francisco/O=DarkShield/OU=Development/CN=localhost"
        
        print_success "SSL certificates generated"
    else
        print_status "SSL certificates already exist"
    fi
}

# Create necessary directories
create_directories() {
    print_status "Creating necessary directories..."
    
    mkdir -p deployments/{config,logs,init-scripts,ssl}
    mkdir -p backend/{src,proto}
    mkdir -p frontend/{lib,web,test}
    
    print_success "Directories created"
}

# Start the development stack
start_stack() {
    print_status "Starting DarkShield development stack..."
    
    cd deployments
    docker-compose up -d
    
    print_success "Development stack started"
    print_status "Services:"
    print_status "  - Backend API: http://localhost:8080"
    print_status "  - Proxy (HTTP): http://localhost"
    print_status "  - Proxy (HTTPS): https://localhost:8443"
    print_status "  - PostgreSQL: localhost:5432"
    print_status "  - Redis: localhost:6379"
    print_status "  - MinIO Console: http://localhost:9001"
}

# Stop the development stack
stop_stack() {
    print_status "Stopping DarkShield development stack..."
    
    cd deployments
    docker-compose down
    
    print_success "Development stack stopped"
}

# Show logs
show_logs() {
    cd deployments
    docker-compose logs -f "$@"
}

# Run health check
health_check() {
    print_status "Running health check on all services..."
    
    cd deployments
    
    # Check backend
    if curl -f http://localhost:8080/health &> /dev/null; then
        print_success "Backend is healthy"
    else
        print_error "Backend is not responding"
    fi
    
    # Check proxy
    if curl -f http://localhost/health &> /dev/null; then
        print_success "Proxy is healthy"
    else
        print_error "Proxy is not responding"
    fi
    
    # Check PostgreSQL
    if docker-compose exec -T postgres pg_isready -U darkshield -d darkshield &> /dev/null; then
        print_success "PostgreSQL is healthy"
    else
        print_error "PostgreSQL is not responding"
    fi
    
    # Check Redis
    if docker-compose exec -T redis redis-cli ping | grep -q PONG; then
        print_success "Redis is healthy"
    else
        print_error "Redis is not responding"
    fi
    
    # Check MinIO
    if curl -f http://localhost:9000/minio/health/live &> /dev/null; then
        print_success "MinIO is healthy"
    else
        print_error "MinIO is not responding"
    fi
}

# Show usage
usage() {
    echo "DarkShield Development Environment Script"
    echo
    echo "Usage: $0 [COMMAND]"
    echo
    echo "Commands:"
    echo "  setup      Set up the development environment"
    echo "  start      Start the development stack"
    echo "  stop       Stop the development stack"
    echo "  restart    Restart the development stack"
    echo "  logs       Show logs for all services (or specify service)"
    echo "  health     Run health check on all services"
    echo "  clean      Clean up containers and volumes"
    echo "  help       Show this help message"
    echo
    echo "Examples:"
    echo "  $0 setup"
    echo "  $0 start"
    echo "  $0 logs backend"
    echo "  $0 health"
}

# Clean up
clean() {
    print_status "Cleaning up Docker resources..."
    
    cd deployments
    docker-compose down -v --remove-orphans
    docker system prune -f
    
    print_success "Cleanup completed"
}

# Main script logic
case "${1:-help}" in
    setup)
        check_docker
        check_docker_compose
        create_directories
        setup_env
        generate_ssl
        print_success "Development environment setup completed!"
        print_warning "Don't forget to edit deployments/.env with your configuration"
        ;;
    start)
        check_docker
        check_docker_compose
        start_stack
        ;;
    stop)
        check_docker
        check_docker_compose
        stop_stack
        ;;
    restart)
        check_docker
        check_docker_compose
        stop_stack
        sleep 2
        start_stack
        ;;
    logs)
        check_docker
        check_docker_compose
        shift
        show_logs "$@"
        ;;
    health)
        check_docker
        check_docker_compose
        health_check
        ;;
    clean)
        check_docker
        check_docker_compose
        clean
        ;;
    help|*)
        usage
        ;;
esac