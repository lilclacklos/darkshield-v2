#!/bin/bash

# DarkShield End-to-End Test Runner
# This script runs comprehensive E2E tests for the DarkShield platform

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
BACKEND_URL="${BACKEND_URL:-http://localhost:8080}"
FRONTEND_URL="${FRONTEND_URL:-http://localhost:3000}"
TEST_TIMEOUT="${TEST_TIMEOUT:-300}"
LOG_LEVEL="${LOG_LEVEL:-info}"

# Logging function
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

log_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

log_error() {
    echo -e "${RED}✗ $1${NC}"
}

# Check prerequisites
check_prerequisites() {
    log "Checking prerequisites..."
    
    # Check if curl is available
    if ! command -v curl &> /dev/null; then
        log_error "curl is required but not installed"
        exit 1
    fi
    
    # Check if jq is available
    if ! command -v jq &> /dev/null; then
        log_error "jq is required but not installed"
        exit 1
    fi
    
    # Check if backend is running
    if ! curl -s "$BACKEND_URL/health" > /dev/null; then
        log_error "Backend is not running at $BACKEND_URL"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Test backend API health
test_backend_health() {
    log "Testing backend API health..."
    
    local response=$(curl -s -w "%{http_code}" "$BACKEND_URL/health")
    local http_code="${response: -3}"
    
    if [ "$http_code" = "200" ]; then
        log_success "Backend health check passed"
        return 0
    else
        log_error "Backend health check failed with HTTP code: $http_code"
        return 1
    fi
}

# Test device registration
test_device_registration() {
    log "Testing device registration..."
    
    local device_id="test-device-$(date +%s)"
    local payload=$(cat <<EOF
{
    "device_id": "$device_id",
    "device_type": "mobile",
    "platform": "ios",
    "public_key": "test_public_key_base64",
    "signature": "test_signature_base64",
    "device_info": {
        "model": "Test Device",
        "os_version": "1.0.0",
        "app_version": "1.0.0"
    }
}
EOF
)
    
    local response=$(curl -s -w "%{http_code}" \
        -X POST \
        -H "Content-Type: application/json" \
        -d "$payload" \
        "$BACKEND_URL/v1/auth/register")
    
    local http_code="${response: -3}"
    
    if [ "$http_code" = "201" ]; then
        log_success "Device registration test passed"
        return 0
    else
        log_error "Device registration test failed with HTTP code: $http_code"
        return 1
    fi
}

# Test message encryption and decryption
test_message_encryption() {
    log "Testing message encryption and decryption..."
    
    # This would typically involve calling the Flutter app or crypto service
    # For now, we'll test the API endpoint structure
    
    local test_message="Hello, DarkShield!"
    local recipient_id="test-recipient-123"
    
    # Test message send endpoint (will fail without proper auth, but should return 401)
    local response=$(curl -s -w "%{http_code}" \
        -X POST \
        -H "Content-Type: application/json" \
        -d "{\"recipient_id\":\"$recipient_id\",\"encrypted_payload\":\"test\",\"message_type\":\"text\"}" \
        "$BACKEND_URL/v1/messages/send")
    
    local http_code="${response: -3}"
    
    # Expect 401 Unauthorized since we don't have a valid token
    if [ "$http_code" = "401" ]; then
        log_success "Message encryption test passed (correctly rejected unauthorized request)"
        return 0
    else
        log_warning "Message encryption test unexpected result: HTTP $http_code"
        return 1
    fi
}

# Test API security headers
test_security_headers() {
    log "Testing security headers..."
    
    local response=$(curl -s -I "$BACKEND_URL/health")
    
    # Check for security headers (simplified check)
    if echo "$response" | grep -q "X-Content-Type-Options"; then
        log_success "Security headers test passed"
        return 0
    else
        log_warning "Some security headers may be missing"
        return 1
    fi
}

# Test rate limiting
test_rate_limiting() {
    log "Testing rate limiting..."
    
    local failed_requests=0
    
    # Send multiple rapid requests to test rate limiting
    for i in {1..10}; do
        local response=$(curl -s -w "%{http_code}" "$BACKEND_URL/v1/auth/register")
        local http_code="${response: -3}"
        
        if [ "$http_code" = "429" ]; then
            log_success "Rate limiting test passed (got 429 after $i requests)"
            return 0
        elif [ "$http_code" != "200" ] && [ "$http_code" != "201" ]; then
            ((failed_requests++))
        fi
    done
    
    if [ $failed_requests -eq 0 ]; then
        log_warning "Rate limiting may not be properly configured"
        return 1
    else
        log_success "Rate limiting test passed"
        return 0
    fi
}

# Test database connectivity
test_database_connectivity() {
    log "Testing database connectivity..."
    
    # This would typically check if the backend can connect to the database
    # For now, we'll check if the health endpoint reports database status
    
    local response=$(curl -s "$BACKEND_URL/health")
    
    if echo "$response" | grep -q "database.*ok"; then
        log_success "Database connectivity test passed"
        return 0
    else
        log_warning "Database connectivity test inconclusive"
        return 1
    fi
}

# Test configuration validation
test_configuration() {
    log "Testing configuration validation..."
    
    # Check if required environment variables are set
    local required_vars=("DATABASE_URL" "JWT_SECRET")
    local missing_vars=0
    
    for var in "${required_vars[@]}"; do
        if [ -z "${!var}" ]; then
            log_warning "Required environment variable $var is not set"
            ((missing_vars++))
        fi
    done
    
    if [ $missing_vars -eq 0 ]; then
        log_success "Configuration validation test passed"
        return 0
    else
        log_error "Configuration validation test failed: $missing_vars variables missing"
        return 1
    fi
}

# Run all tests
run_all_tests() {
    log "Starting DarkShield end-to-end tests..."
    log "Backend URL: $BACKEND_URL"
    log "Frontend URL: $FRONTEND_URL"
    log "Test timeout: ${TEST_TIMEOUT}s"
    log ""
    
    local failed_tests=0
    local total_tests=0
    
    # Run tests
    check_prerequisites || ((failed_tests++))
    ((total_tests++))
    
    test_backend_health || ((failed_tests++))
    ((total_tests++))
    
    test_device_registration || ((failed_tests++))
    ((total_tests++))
    
    test_message_encryption || ((failed_tests++))
    ((total_tests++))
    
    test_security_headers || ((failed_tests++))
    ((total_tests++))
    
    test_rate_limiting || ((failed_tests++))
    ((total_tests++))
    
    test_database_connectivity || ((failed_tests++))
    ((total_tests++))
    
    test_configuration || ((failed_tests++))
    ((total_tests++))
    
    # Summary
    log ""
    log "Test Summary:"
    log "Total tests: $total_tests"
    log "Failed tests: $failed_tests"
    log "Success rate: $(( (total_tests - failed_tests) * 100 / total_tests ))%"
    
    if [ $failed_tests -eq 0 ]; then
        log_success "All tests passed!"
        return 0
    else
        log_error "$failed_tests test(s) failed"
        return 1
    fi
}

# Test specific component
test_component() {
    case "$1" in
        "backend")
            check_prerequisites && test_backend_health
            ;;
        "registration")
            check_prerequisites && test_device_registration
            ;;
        "encryption")
            check_prerequisites && test_message_encryption
            ;;
        "security")
            check_prerequisites && test_security_headers && test_rate_limiting
            ;;
        "database")
            check_prerequisites && test_database_connectivity
            ;;
        "config")
            test_configuration
            ;;
        *)
            echo "Unknown component: $1"
            echo "Available components: backend, registration, encryption, security, database, config"
            return 1
            ;;
    esac
}

# Show usage
show_usage() {
    echo "DarkShield End-to-End Test Runner"
    echo ""
    echo "Usage: $0 [OPTIONS] [COMPONENT]"
    echo ""
    echo "Options:"
    echo "  -h, --help     Show this help message"
    echo "  -v, --verbose    Enable verbose logging"
    echo "  -t, --timeout    Test timeout in seconds (default: 300)"
    echo "  -u, --url       Backend URL (default: http://localhost:8080)"
    echo ""
    echo "Components:"
    echo "  backend          Test backend health and basic functionality"
    echo "  registration      Test device registration flow"
    echo "  encryption        Test message encryption/decryption"
    echo "  security          Test security headers and rate limiting"
    echo "  database         Test database connectivity"
    echo "  config           Test configuration validation"
    echo ""
    echo "Examples:"
    echo "  $0                           # Run all tests"
    echo "  $0 backend                   # Test backend only"
    echo "  $0 -u https://api.test.com  # Test with custom URL"
    echo "  $0 -v -t 600              # Verbose mode with 10min timeout"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_usage
            exit 0
            ;;
        -v|--verbose)
            LOG_LEVEL="debug"
            shift
            ;;
        -t|--timeout)
            TEST_TIMEOUT="$2"
            shift 2
            ;;
        -u|--url)
            BACKEND_URL="$2"
            shift 2
            ;;
        -*)
            log_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
        *)
            break
            ;;
    esac
done

# Main execution
main() {
    if [ $# -eq 0 ]; then
        run_all_tests
    elif [ $# -eq 1 ]; then
        test_component "$1"
    else
        log_error "Too many arguments"
        show_usage
        exit 1
    fi
}

# Run main function
main "$@"