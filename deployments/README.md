# DarkShield Deployment Guide

This guide covers the complete deployment process for the DarkShield secure messaging platform, from local development to production Kubernetes clusters.

## Quick Start

### Local Development

```bash
# 1. Clone and setup
git clone <repository-url>
cd darkshield
make quick-start

# 2. Check health
make health

# 3. View logs
make dev-logs
```

### Production Deployment

```bash
# 1. Validate manifests
make k8s-validate

# 2. Deploy to staging
ENVIRONMENT=staging make k8s-deploy

# 3. Check status
ENVIRONMENT=staging make k8s-status
```

## Architecture Overview

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Clients       │    │   Edge Layer    │    │   Core Services │
│                 │    │                 │    │                 │
│ • Mobile App    │◄──►│ • QUIC Proxy    │◄──►│ • Backend API   │
│ • Desktop App   │    │ • TLS Termination│   │ • Auth Service  │
│ • Web Client    │    │ • Rate Limiting │   │ • Message Queue │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                                       │
                       ┌─────────────────┐            │
                       │   Storage       │◄───────────┤
                       │                 │            │
                       │ • PostgreSQL    │            │
                       │ • Redis         │            │
                       │ • MinIO         │            │
                       └─────────────────┘            │
```

## Security Architecture

### Zero-Trust Network Policies

- **Default Deny**: All traffic blocked by default
- **Micro-segmentation**: Services can only communicate with required dependencies
- **Egress Filtering**: Controlled outbound traffic
- **mTLS**: Mutual TLS between services (optional with service mesh)

### Data Protection

- **Encryption at Rest**: All data encrypted with customer-managed keys
- **Encryption in Transit**: TLS 1.3 with perfect forward secrecy
- **End-to-End Encryption**: Client-side encryption for all user content
- **Metadata Minimization**: Minimal data collection and storage

### Container Security

- **Minimal Images**: Distrowless and minimal base images
- **Non-Root Execution**: All containers run as non-root users
- **Read-Only Filesystems**: Immutable container filesystems
- **Security Scanning**: Automated vulnerability scanning

## Environment Configuration

### Local Development

| Service | Port | Protocol | Purpose |
|---------|------|----------|---------|
| Backend API | 8080 | HTTP/2 | Main API endpoint |
| Proxy (HTTP) | 80 | HTTP | Health checks, redirects |
| Proxy (HTTPS) | 8443 | HTTPS/QUIC | Secure API gateway |
| PostgreSQL | 5432 | TCP | Primary database |
| Redis | 6379 | TCP | Cache, sessions |
| MinIO API | 9000 | HTTP | Object storage |
| MinIO Console | 9001 | HTTP | Management UI |

### Production

| Component | Replicas | Resources | High Availability |
|-----------|----------|-----------|-------------------|
| Backend | 3+ | 1Gi RAM, 1 CPU | Yes |
| Proxy | 2+ | 256Mi RAM, 0.25 CPU | Yes |
| PostgreSQL | 1 (Stateful) | 2Gi RAM, 1 CPU | Yes (with failover) |
| Redis | 1 (Stateful) | 512Mi RAM, 0.5 CPU | Yes (with cluster) |
| MinIO | 4+ (Stateful) | 1Gi RAM, 1 CPU | Yes (distributed) |

## Deployment Methods

### 1. Docker Compose (Local Development)

```bash
# Setup environment
./scripts/dev-env.sh setup

# Start services
./scripts/dev-env.sh start

# View logs
./scripts/dev-env.sh logs backend

# Stop services
./scripts/dev-env.sh stop
```

### 2. Kubernetes Manifests

```bash
# Validate manifests
./scripts/k8s-manage.sh validate

# Deploy to staging
ENVIRONMENT=staging ./scripts/k8s-manage.sh deploy-manifests

# Check status
./scripts/k8s-manage.sh status
```

### 3. Helm Charts (Recommended)

```bash
# Deploy to staging
helm upgrade --install darkshield ./deployments/helm \
  --namespace darkshield-staging \
  --create-namespace \
  --values deployments/helm/values-staging.yaml

# Deploy to production
helm upgrade --install darkshield ./deployments/helm \
  --namespace darkshield-production \
  --create-namespace \
  --values deployments/helm/values-production.yaml
```

## Configuration Management

### Environment Variables

Required variables for all environments:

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

# Application
RUST_LOG=info
SERVER_HOST=0.0.0.0
SERVER_PORT=8080
```

### Secret Management

Production secrets should be managed using:

1. **Kubernetes Secrets**: For application secrets
2. **External Secret Store**: HashiCorp Vault, AWS Secrets Manager
3. **Sealed Secrets**: GitOps-friendly secret management

Example:

```bash
# Create Kubernetes secret
kubectl create secret generic darkshield-secrets \
  --from-literal=postgres-password="$POSTGRES_PASSWORD" \
  --from-literal=jwt-secret="$JWT_SECRET" \
  --from-literal=encryption-key="$ENCRYPTION_KEY" \
  --namespace darkshield-production
```

## Monitoring and Observability

### Health Checks

All services implement comprehensive health checks:

- **Liveness Probe**: Service is running
- **Readiness Probe**: Service is ready to accept traffic
- **Startup Probe**: Service is starting up

### Metrics

Prometheus metrics exposed on `/metrics`:

- HTTP request metrics (latency, error rate, throughput)
- Database connection pool metrics
- Redis cache metrics
- Custom business metrics

### Logging

Structured JSON logging with correlation IDs:

```json
{
  "timestamp": "2024-01-01T00:00:00Z",
  "level": "info",
  "message": "User authenticated successfully",
  "correlation_id": "req-123456",
  "user_id": "user-789",
  "ip_address": "192.168.1.1"
}
```

### Alerting

Recommended alerts:

- High error rate (>5% for 5 minutes)
- Service unavailable (down for 1 minute)
- Database connection pool exhaustion
- High memory usage (>90% for 5 minutes)
- Security events (failed auth attempts)

## Scaling and Performance

### Horizontal Scaling

```bash
# Scale backend deployment
kubectl scale deployment backend --replicas=5 -n darkshield-production

# Configure autoscaling
kubectl autoscale deployment backend \
  --cpu-percent=70 \
  --min=3 \
  --max=20 \
  -n darkshield-production
```

### Database Optimization

- **Connection Pooling**: PgBouncer for connection management
- **Read Replicas**: For read-heavy workloads
- **Partitioning**: For large tables (messages, audit logs)
- **Indexing**: Optimal indexes for query performance

### Caching Strategy

- **Redis**: Session storage, rate limiting, temporary data
- **Application Cache**: In-memory caching for frequently accessed data
- **CDN**: Static assets and API responses where appropriate

## Security Best Practices

### Network Security

```yaml
# Example network policy
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-policy
spec:
  podSelector:
    matchLabels:
      app: backend
  policyTypes:
  - Ingress
  - Egress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: proxy
    ports:
    - protocol: TCP
      port: 8080
  egress:
  - to:
    - podSelector:
        matchLabels:
          app: postgres
    ports:
    - protocol: TCP
      port: 5432
```

### Container Security

```dockerfile
# Security-hardened container
FROM debian:bookworm-slim

# Non-root user
RUN useradd -r -s /bin/false darkshield

# Minimal installation
RUN apt-get update && apt-get install -y \
    ca-certificates \
    libssl3 \
    && rm -rf /var/lib/apt/lists/*

# Security context
USER darkshield
```

### Secret Rotation

Implement automated secret rotation:

1. **Database Credentials**: Rotate every 90 days
2. **API Keys**: Rotate every 60 days
3. **Encryption Keys**: Rotate annually with key rotation protocol

## Disaster Recovery

### Backup Strategy

1. **Database Backups**: Daily automated backups with point-in-time recovery
2. **Object Storage**: Cross-region replication
3. **Configuration**: Version control with Git
4. **State**: Regular exports of application state

### Recovery Procedures

1. **Database Recovery**: Restore from backup with PITR
2. **Application Recovery**: Redeploy from container registry
3. **Configuration Recovery**: Restore from Git
4. **Data Validation**: Verify data integrity post-recovery

## Troubleshooting

### Common Issues

1. **Container Startup Failures**
   ```bash
   # Check logs
   kubectl logs -f deployment/backend -n darkshield-production
   
   # Describe pod for errors
   kubectl describe pod <pod-name> -n darkshield-production
   ```

2. **Database Connection Issues**
   ```bash
   # Test connectivity
   kubectl exec -it deployment/backend -n darkshield-production -- \
     nc -zv postgres-service 5432
   
   # Check connection string
   kubectl get secret darkshield-secrets -o yaml -n darkshield-production
   ```

3. **Performance Issues**
   ```bash
   # Check resource usage
   kubectl top pods -n darkshield-production
   
   # Check database performance
   kubectl exec -it deployment/postgres -n darkshield-production -- \
     psql -U darkshield -c "SELECT * FROM pg_stat_activity;"
   ```

### Debug Tools

- **kubectl**: Kubernetes CLI
- **helm**: Helm package manager
- **stern**: Multi-pod log tailing
- **kubectx/kubens**: Context switching
- **lens**: Kubernetes GUI

## Support and Maintenance

### Regular Maintenance

1. **Weekly**: Review logs and metrics
2. **Monthly**: Security updates and patches
3. **Quarterly**: Performance tuning and capacity planning
4. **Annually**: Security audit and penetration testing

### Emergency Procedures

1. **Security Incident**: Immediate isolation and forensics
2. **Service Outage**: Failover to backup systems
3. **Data Corruption**: Restore from recent backup
4. **Performance Degradation**: Scale out resources

### Contact Information

- **DevOps Team**: devops@darkshield.io
- **Security Team**: security@darkshield.io
- **On-call Engineer**: oncall@darkshield.io

For detailed architecture information, see [docs/architecture/](../architecture/)