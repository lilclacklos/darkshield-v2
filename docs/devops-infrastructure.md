# DarkShield DevOps Infrastructure

This document provides comprehensive guidance for setting up, deploying, and managing the DarkShield secure messaging platform infrastructure.

## Table of Contents

1. [Overview](#overview)
2. [Local Development](#local-development)
3. [Docker Configuration](#docker-configuration)
4. [Kubernetes Deployment](#kubernetes-deployment)
5. [Helm Charts](#helm-charts)
6. [CI/CD Pipelines](#cicd-pipelines)
7. [Security Configuration](#security-configuration)
8. [Monitoring and Logging](#monitoring-and-logging)
9. [Troubleshooting](#troubleshooting)

## Overview

The DarkShield infrastructure is designed with security, scalability, and zero-trust principles in mind. It consists of:

- **Backend API**: Rust-based microservices handling authentication, messaging, and data distribution
- **Database Layer**: PostgreSQL for structured data, Redis for caching
- **Object Storage**: MinIO for encrypted file storage
- **Edge Layer**: QUIC-capable reverse proxy with TLS termination
- **Container Orchestration**: Kubernetes with network policies and security controls

## Local Development

### Prerequisites

- Docker 20.10+
- Docker Compose 2.0+
- OpenSSL (for certificate generation)
- Make (optional, for convenience)

### Quick Start

1. **Setup Development Environment**
   ```bash
   ./scripts/dev-env.sh setup
   ```

2. **Configure Environment Variables**
   ```bash
   cp deployments/.env.example deployments/.env
   # Edit deployments/.env with your configuration
   ```

3. **Start the Stack**
   ```bash
   ./scripts/dev-env.sh start
   ```

4. **Verify Health**
   ```bash
   ./scripts/dev-env.sh health
   ```

### Development Services

| Service | Port | Description |
|---------|------|-------------|
| Backend API | 8080 | Main API endpoint |
| Proxy (HTTP) | 80 | HTTP redirect and health checks |
| Proxy (HTTPS) | 8443 | HTTPS endpoint with QUIC support |
| PostgreSQL | 5432 | Primary database |
| Redis | 6379 | Cache and session store |
| MinIO API | 9000 | Object storage API |
| MinIO Console | 9001 | Web management interface |

### Development Scripts

- `./scripts/dev-env.sh setup` - Initialize development environment
- `./scripts/dev-env.sh start` - Start all services
- `./scripts/dev-env.sh stop` - Stop all services
- `./scripts/dev-env.sh logs [service]` - View service logs
- `./scripts/dev-env.sh health` - Check service health
- `./scripts/dev-env.sh clean` - Clean up containers and volumes

## Docker Configuration

### Multi-Stage Backend Build

The backend uses a multi-stage Docker build for security and efficiency:

1. **Build Stage**: Compiles Rust code with all build dependencies
2. **Runtime Stage**: Minimal Debian image with only runtime dependencies

```dockerfile
# Build stage
FROM rust:1.75-slim as builder
# ... build steps ...

# Runtime stage
FROM debian:bookworm-slim
# ... runtime configuration ...
```

### QUIC Proxy Configuration

The nginx-based proxy supports:
- HTTP/2 and HTTP/3 (QUIC)
- TLS 1.3 with modern cipher suites
- Rate limiting and DDoS protection
- WebSocket support for real-time features

### Environment Variables

Key environment variables for configuration:

```bash
# Database
DATABASE_URL=postgresql://user:pass@host:5432/dbname

# Object Storage
MINIO_ENDPOINT=minio:9000
MINIO_ACCESS_KEY=access_key
MINIO_SECRET_KEY=secret_key

# Security
JWT_SECRET=your_jwt_secret_minimum_32_bytes
ENCRYPTION_KEY=your_32_byte_encryption_key

# Development
DEV_MODE=true
RUST_LOG=info
```

## Kubernetes Deployment

### Prerequisites

- Kubernetes cluster 1.24+
- kubectl configured
- Helm 3.8+ (for Helm deployments)
- StorageClass configured for persistent volumes

### Zero-Trust Network Policies

The deployment includes comprehensive network policies:

- **Default Deny**: All traffic is denied by default
- **Explicit Allow**: Only necessary traffic is permitted
- **Service Segmentation**: Each service can only communicate with required dependencies

```yaml
# Example: Backend can only access database on port 5432
- from:
  - podSelector:
      matchLabels:
        app: backend
  to:
  - podSelector:
      matchLabels:
        app: postgres
  ports:
  - protocol: TCP
    port: 5432
```

### Security Contexts

All pods run with non-root users and minimal privileges:

```yaml
securityContext:
  runAsNonRoot: true
  runAsUser: 1000
  runAsGroup: 1000
  fsGroup: 1000
  capabilities:
    drop:
      - ALL
```

### Stateful Services

Database and storage services use StatefulSets for:
- Stable network identifiers
- Ordered deployment and scaling
- Persistent storage with PVCs

### Deployment Commands

```bash
# Deploy using manifests
./scripts/k8s-manage.sh deploy-manifests

# Deploy using Helm
./scripts/k8s-manage.sh deploy-helm

# Check deployment status
./scripts/k8s-manage.sh status

# View logs
./scripts/k8s-manage.sh logs backend
```

## Helm Charts

### Chart Structure

```
helm/
├── Chart.yaml          # Chart metadata
├── values.yaml         # Default configuration
├── templates/          # Kubernetes templates
│   ├── _helpers.tpl    # Template helpers
│   ├── secrets.yaml    # Secret management
│   └── *.yaml          # Resource templates
└── values-staging.yaml # Environment-specific values
```

### Configuration Management

Use environment-specific values files:

```bash
# Staging
helm upgrade --install darkshield . \
  --namespace darkshield-staging \
  --values values-staging.yaml

# Production
helm upgrade --install darkshield . \
  --namespace darkshield-production \
  --values values-production.yaml
```

### Custom Values

Override default values as needed:

```yaml
# Custom values.yaml
backend:
  replicaCount: 5
  resources:
    limits:
      cpu: "2000m"
      memory: "2Gi"

monitoring:
  serviceMonitor:
    enabled: true
```

## CI/CD Pipelines

### Workflow Triggers

- **Push to main/develop**: Triggers full CI/CD pipeline
- **Pull requests**: Triggers CI checks only
- **Manual dispatch**: Allows manual deployment triggers

### Rust CI Pipeline

1. **Code Quality**: `cargo fmt`, `cargo clippy`
2. **Testing**: `cargo test` with coverage
3. **Security**: `cargo audit`, Trivy scanning
4. **Build**: Multi-architecture Docker builds

### Flutter CI Pipeline

1. **Analysis**: `flutter analyze`
2. **Testing**: `flutter test` with coverage
3. **Build**: Web and mobile builds
4. **Security**: Dependency scanning

### Docker Build Pipeline

1. **Multi-arch builds**: AMD64 and ARM64 support
2. **Layer caching**: GitHub Actions cache for faster builds
3. **Security scanning**: Trivy vulnerability scanning
4. **Registry push**: Automated pushing to container registry

### Kubernetes Deployment Pipeline

1. **Validation**: kubeval and kubectl dry-run
2. **Helm linting**: Chart validation
3. **Staging deployment**: Automated deployment to staging
4. **Production deployment**: Manual approval required
5. **Post-deployment scans**: Security validation

## Security Configuration

### Secret Management

Secrets are managed using Kubernetes secrets:

```bash
# Create secrets from environment variables
kubectl create secret generic darkshield-secrets \
  --from-literal=postgres-password="$POSTGRES_PASSWORD" \
  --from-literal=jwt-secret="$JWT_SECRET" \
  --from-literal=encryption-key="$ENCRYPTION_KEY"
```

### SSL/TLS Configuration

For production, use cert-manager for automatic certificate management:

```yaml
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: darkshield-tls
spec:
  secretName: darkshield-tls
  issuerRef:
    name: letsencrypt-prod
  dnsNames:
    - api.darkshield.io
```

### Container Security

- **Minimal base images**: Use distroless or minimal Alpine images
- **Non-root execution**: All containers run as non-root users
- **Read-only filesystem**: Immutable container filesystems
- **Security scanning**: Automated vulnerability scanning

### Network Security

- **Zero-trust policies**: Default deny network policies
- **Service mesh**: Optional Istio integration for mTLS
- **Ingress control**: Restricted ingress with TLS termination
- **Egress filtering**: Controlled outbound traffic

## Monitoring and Logging

### Application Metrics

The backend exposes Prometheus metrics on `/metrics`:

- Request latency and error rates
- Database connection pool metrics
- Redis cache hit rates
- Custom business metrics

### Health Checks

All services implement comprehensive health checks:

```yaml
livenessProbe:
  httpGet:
    path: /health
    port: 8080
  initialDelaySeconds: 30
  periodSeconds: 10

readinessProbe:
  httpGet:
    path: /ready
    port: 8080
  initialDelaySeconds: 5
  periodSeconds: 5
```

### Logging Strategy

- **Structured logging**: JSON format for parsing
- **Log levels**: Configurable log levels (error, warn, info, debug)
- **Correlation IDs**: Request tracing across services
- **Log aggregation**: Centralized logging with ELK stack

### Alerting

Configure alerts for:
- High error rates
- Service availability issues
- Resource exhaustion
- Security events

## Troubleshooting

### Common Issues

1. **Container startup failures**
   ```bash
   # Check container logs
   docker-compose logs backend
   
   # Check resource usage
   docker stats
   ```

2. **Database connection issues**
   ```bash
   # Test database connectivity
   docker-compose exec postgres pg_isready
   
   # Check connection string
   docker-compose exec backend env | grep DATABASE_URL
   ```

3. **Kubernetes deployment issues**
   ```bash
   # Check pod status
   kubectl get pods -n darkshield-staging
   
   # Describe pod for detailed errors
   kubectl describe pod <pod-name> -n darkshield-staging
   
   # Check events
   kubectl get events -n darkshield-staging --sort-by='.lastTimestamp'
   ```

4. **Network policy issues**
   ```bash
   # Test connectivity between pods
   kubectl exec -it <pod-name> -n darkshield-staging -- nslookup postgres-service
   
   # Check network policies
   kubectl get networkpolicies -n darkshield-staging
   ```

### Debug Commands

```bash
# Port forward for local debugging
kubectl port-forward -n darkshield-staging service/backend-service 8080:8080

# Exec into container
kubectl exec -it <pod-name> -n darkshield-staging -- /bin/bash

# Check resource usage
kubectl top pods -n darkshield-staging

# View recent logs
kubectl logs -n darkshield-staging -l app=backend --tail=100
```

### Performance Tuning

1. **Database optimization**
   - Configure connection pooling
   - Add appropriate indexes
   - Monitor query performance

2. **Cache optimization**
   - Configure Redis memory limits
   - Implement cache warming strategies
   - Monitor cache hit rates

3. **Container resources**
   - Right-size CPU/memory requests
   - Configure horizontal pod autoscaling
   - Monitor resource utilization

## Support

For infrastructure issues or questions:
1. Check this documentation
2. Review GitHub Issues
3. Contact the DevOps team
4. Consult the architecture documentation in `docs/architecture/`