# Local Development Setup

This guide provides comprehensive instructions for setting up a local development environment for the DarkShield secure messaging platform.

## 🎯 Prerequisites

### System Requirements
- **Operating System**: Linux (Ubuntu 20.04+), macOS (10.15+), or Windows 10+
- **Memory**: Minimum 8GB RAM (16GB recommended)
- **Storage**: Minimum 20GB free disk space
- **Network**: Internet connection for package downloads

### Required Software

#### Development Tools
- **Git**: Version control system
- **Docker**: Container platform (v20.10+)
- **Docker Compose**: Container orchestration (v2.0+)
- **Make**: Build automation tool
- **Curl**: HTTP client for testing

#### Backend Development
- **Rust**: Programming language (1.70+)
- **Cargo**: Rust package manager
- **PostgreSQL**: Database (v14+)
- **Redis**: Cache and session storage (v6+)

#### Frontend Development
- **Flutter**: UI framework (3.10+)
- **Dart**: Programming language (3.0+)
- **Android Studio** (for Android development)
- **Xcode** (for iOS development, macOS only)

#### Optional Tools
- **VS Code**: Code editor with extensions
- **Postman**: API testing tool
- **DBeaver**: Database management tool
- **Wireshark**: Network analysis tool

## 🚀 Quick Start

### 1. Clone Repository
```bash
git clone https://github.com/darkshield/darkshield.git
cd darkshield
```

### 2. Environment Setup
```bash
# Copy environment template
cp .env.example .env

# Edit environment variables
nano .env
```

### 3. Start Development Stack
```bash
# Start all services
make quick-start

# Verify services are running
make health
```

### 4. Setup Development Tools
```bash
# Install Rust toolchain
make setup-rust

# Install Flutter toolchain
make setup-flutter

# Install development dependencies
make setup-deps
```

### 5. Run Tests
```bash
# Run backend tests
make test-backend

# Run frontend tests
make test-frontend

# Run integration tests
make test-integration
```

## 🔧 Detailed Setup

### Backend Development Environment

#### Rust Installation
```bash
# Install Rust using rustup
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source ~/.cargo/env

# Verify installation
rustc --version
cargo --version

# Install development components
rustup component add rustfmt clippy rust-src
```

#### Database Setup
```bash
# Start PostgreSQL using Docker
docker run --name darkshield-postgres \
  -e POSTGRES_DB=darkshield_dev \
  -e POSTGRES_USER=darkshield \
  -e POSTGRES_PASSWORD=darkshield \
  -p 5432:5432 \
  -d postgres:14

# Run database migrations
cd backend
cargo install sqlx-cli
sqlx database create --database-url "postgresql://darkshield:darkshield@localhost:5432/darkshield_dev"
sqlx migrate run --database-url "postgresql://darkshield:darkshield@localhost:5432/darkshield_dev"
```

#### Redis Setup
```bash
# Start Redis using Docker
docker run --name darkshield-redis \
  -p 6379:6379 \
  -d redis:6-alpine
```

#### Backend Development
```bash
# Navigate to backend directory
cd backend

# Build project
cargo build

# Run in development mode
cargo run

# Run with hot reload (requires cargo-watch)
cargo install cargo-watch
cargo watch -x run

# Run tests
cargo test

# Run with coverage
cargo install cargo-tarpaulin
cargo tarpaulin --out Html
```

### Frontend Development Environment

#### Flutter Installation
```bash
# Download Flutter SDK
wget https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.10.0-stable.tar.xz
tar xf flutter_linux_3.10.0-stable.tar.xz

# Add to PATH
export PATH="$PATH:`pwd`/flutter/bin"

# Verify installation
flutter doctor

# Accept Android licenses (if developing for Android)
flutter doctor --android-licenses
```

#### iOS Development Setup (macOS only)
```bash
# Install Xcode from App Store
# Install additional iOS dependencies
sudo gem install cocoapods
pod setup
```

#### Android Development Setup
```bash
# Install Android Studio
# Add Android SDK to PATH
export ANDROID_HOME=$HOME/Android/Sdk
export PATH=$PATH:$ANDROID_HOME/emulator
export PATH=$PATH:$ANDROID_HOME/tools
export PATH=$PATH:$ANDROID_HOME/tools/bin
export PATH=$PATH:$ANDROID_HOME/platform-tools

# Create Android virtual device
flutter emulators
flutter emulators --launch <emulator_id>
```

#### Frontend Development
```bash
# Navigate to frontend directory
cd frontend

# Get dependencies
flutter pub get

# Run in development mode
flutter run

# Run for specific platform
flutter run -d chrome
flutter run -d android
flutter run -d ios

# Run tests
flutter test

# Run with coverage
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
```

## 🐳 Docker Development

### Development Container
```bash
# Build development image
docker build -t darkshield-dev -f docker/Dockerfile.dev .

# Run development container
docker run -it --rm \
  -v $(pwd):/workspace \
  -p 8080:8080 \
  darkshield-dev
```

### Docker Compose Development
```bash
# Start development stack
docker-compose -f docker-compose.dev.yml up -d

# View logs
docker-compose -f docker-compose.dev.yml logs -f

# Stop stack
docker-compose -f docker-compose.dev.yml down
```

## 📝 Environment Configuration

### Environment Variables
```bash
# .env file
# Database Configuration
DATABASE_URL=postgresql://darkshield:darkshield@localhost:5432/darkshield_dev
REDIS_URL=redis://localhost:6379

# Security
JWT_SECRET=your_jwt_secret_minimum_32_bytes_long
ENCRYPTION_KEY=your_32_byte_encryption_key

# MinIO Object Storage
MINIO_ENDPOINT=localhost:9000
MINIO_ACCESS_KEY=minioadmin
MINIO_SECRET_KEY=minioadmin

# Application
RUST_LOG=debug
SERVER_HOST=0.0.0.0
SERVER_PORT=8080

# Flutter
FLUTTER_API_URL=http://localhost:8080
FLUTTER_LOG_LEVEL=debug
```

### Database Configuration
```sql
-- Create development database
CREATE DATABASE darkshield_dev;
CREATE USER darkshield WITH PASSWORD 'darkshield';
GRANT ALL PRIVILEGES ON DATABASE darkshield_dev TO darkshield;

-- Create test database
CREATE DATABASE darkshield_test;
GRANT ALL PRIVILEGES ON DATABASE darkshield_test TO darkshield;
```

## 🧪 Testing Setup

### Backend Testing
```bash
# Install test dependencies
cargo install cargo-nextest

# Run unit tests
cargo nextest run

# Run integration tests
cargo nextest run --test integration_tests

# Run with specific features
cargo test --features "test-utils"

# Run benchmarks
cargo bench
```

### Frontend Testing
```bash
# Install test dependencies
flutter pub add --dev flutter_test integration_test mockito

# Run unit tests
flutter test

# Run widget tests
flutter test test/widget/

# Run integration tests
flutter test integration_test/

# Generate test coverage
flutter test --coverage
```

### End-to-End Testing
```bash
# Install E2E test dependencies
npm install -g appium
npm install -g webdriverio

# Run E2E tests
make test-e2e

# Run E2E tests with specific browser
make test-e2e BROWSER=chrome
```

## 🔍 Development Tools

### Code Quality Tools

#### Rust
```bash
# Format code
cargo fmt

# Lint code
cargo clippy -- -D warnings

# Check for security issues
cargo audit
cargo deny check

# Check dependencies
cargo outdated
```

#### Flutter
```bash
# Analyze code
flutter analyze

# Format code
dart format .

# Lint code
flutter analyze --fatal-infos
flutter analyze --fatal-warnings

# Check dependencies
flutter pub deps
```

### IDE Configuration

#### VS Code Extensions
```json
{
  "recommendations": [
    "rust-lang.rust-analyzer",
    "Dart-Code.flutter",
    "Dart-Code.dart-code",
    "ms-vscode.vscode-json",
    "redhat.vscode-yaml",
    "ms-kubernetes-tools.vscode-kubernetes-tools",
    "ms-vscode.docker"
  ]
}
```

#### VS Code Settings
```json
{
  "rust-analyzer.checkOnSave.command": "clippy",
  "rust-analyzer.cargo.loadOutDirsFromCheck": true,
  "rust-analyzer.procMacro.enable": true,
  "dart.flutterSdkPath": "flutter",
  "dart.debugExternalLibraries": false,
  "dart.debugSdkLibraries": false,
  "files.exclude": {
    "**/.git": true,
    "**/.DS_Store": true,
    "**/node_modules": true,
    "**/build": true,
    "**/.dart_tool": true,
    "**/ios/Pods": true
  }
}
```

## 🐛 Debugging

### Backend Debugging
```bash
# Run with debugger
rust-gdb target/debug/darkshield-server

# Run with strace
strace -e trace=network cargo run

# Memory profiling
valgrind --tool=memcheck cargo run
```

### Frontend Debugging
```bash
# Flutter debug mode
flutter run --debug

# Flutter profile mode
flutter run --profile

# Observatory debugger
flutter run --debug --observatory-port=8080
```

### Database Debugging
```bash
# Connect to PostgreSQL
psql -h localhost -U darkshield -d darkshield_dev

# View query logs
docker logs darkshield-postgres

# Redis CLI
redis-cli -h localhost -p 6379
```

## 📊 Performance Monitoring

### Backend Profiling
```bash
# Install profiling tools
cargo install cargo-flamegraph

# Generate flame graph
cargo flamegraph --bin darkshield-server

# CPU profiling
perf record --call-graph=dwarf cargo run
perf report

# Memory profiling
valgrind --tool=massif cargo run
ms_print massif.out.*
```

### Frontend Performance
```bash
# Flutter performance overlay
flutter run --profile --trace-startup

# Performance profiling
flutter run --profile --trace-startup --dump-performance-timeline

# Memory profiling
flutter run --profile --profile-memory
```

## 🔧 Common Development Tasks

### Database Migrations
```bash
# Create new migration
sqlx migrate add <migration_name>

# Run migrations
sqlx migrate run

# Rollback migration
sqlx migrate revert

# Check migration status
sqlx migrate info
```

### API Development
```bash
# Generate API documentation
cargo doc --open

# Run API server
cargo run --bin darkshield-server

# Test API endpoints
curl -X GET http://localhost:8080/health
curl -X POST http://localhost:8080/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{"device_id":"test","device_type":"mobile","platform":"ios","public_key":"test","signature":"test"}'
```

### Mobile App Development
```bash
# Build for Android
flutter build apk --debug
flutter build apk --release

# Build for iOS
flutter build ios --debug
flutter build ios --release

# Build for web
flutter build web

# Run on specific device
flutter devices
flutter run -d <device_id>
```

## 🚨 Troubleshooting

### Common Issues

#### Rust Build Issues
```bash
# Clean build artifacts
cargo clean

# Update dependencies
cargo update

# Check for conflicting dependencies
cargo tree -d
```

#### Flutter Build Issues
```bash
# Clean Flutter
flutter clean

# Get dependencies
flutter pub get

# Upgrade Flutter
flutter upgrade
```

#### Database Connection Issues
```bash
# Check PostgreSQL status
docker ps | grep postgres

# Check database logs
docker logs darkshield-postgres

# Test connection
psql -h localhost -U darkshield -d darkshield_dev -c "SELECT 1;"
```

#### Docker Issues
```bash
# Clean Docker
docker system prune -a

# Rebuild containers
docker-compose build --no-cache

# Check container logs
docker-compose logs -f <service_name>
```

### Getting Help

- **Documentation**: Check the comprehensive documentation in `docs/`
- **Issues**: Report issues on GitHub Issues
- **Discussions**: Join GitHub Discussions for community support
- **Slack**: Join the DarkShield Slack workspace
- **Email**: Contact development team at dev@darkshield.io

---

This local development setup guide should help you get started quickly with DarkShield development. For more specific information, refer to the individual component documentation and API references.