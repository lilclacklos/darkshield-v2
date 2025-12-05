# DarkShield - Secure Messaging Platform

A complete end-to-end encrypted messaging platform featuring a multi-platform Flutter client and a high-performance Rust backend with QUIC/TLS support.

## Project Overview

**DarkShield** is a comprehensive secure messaging solution consisting of two main components:

1. **DarkShield Client**: Multi-platform Flutter application for secure messaging
2. **DarkShield Backend**: Rust-based server with cryptographic operations and storage

---

## Part 1: DarkShield Client (Flutter)

### Client Features

- 🔐 End-to-end encrypted messaging
- 🗝️ Seed phrase-based key derivation
- 📱 Multi-platform support (iOS, Android, Windows, macOS, Linux, Web)
- 🛡️ Secure local storage with platform-specific key management
- 🔄 Double Ratchet algorithm support (scaffolded)
- 📡 Backend communication over QUIC/TCP (scaffolded)

### Supported Platforms

- **iOS**: Keychain-based secure storage
- **Android**: Android Keystore-based secure storage
- **macOS**: Keychain-based secure storage
- **Windows**: Encrypted file-based secure storage
- **Linux**: Encrypted file-based secure storage
- **Web**: (WASM/JS) Placeholder for browser storage

### Client Prerequisites

- Flutter SDK (stable channel)
- Dart SDK ^3.10.3
- For iOS: Xcode 14+
- For Android: Android Studio or SDK
- For desktop platforms: Respective platform SDKs

### Client Setup Instructions

#### 1. Install Flutter

```bash
# Download Flutter SDK
git clone https://github.com/flutter/flutter.git -b stable
export PATH="$PWD/flutter/bin:$PATH"

# Verify installation
flutter doctor
```

#### 2. Platform-Specific Setup

##### iOS Setup

```bash
cd ios
pod install
cd ..
```

##### Android Setup

```bash
# Ensure Android SDK is set up
flutter pub get
```

##### macOS Setup

```bash
cd macos
pod install
cd ..
```

##### Windows Setup

```bash
# Requires Visual Studio 2022 with C++ development tools
flutter config --enable-windows-desktop
```

##### Linux Setup

```bash
# Install required dependencies
sudo apt-get install -y build-essential cmake ninja-build

# Enable Linux desktop
flutter config --enable-linux-desktop
```

##### Web Setup

```bash
# Enable web support
flutter config --enable-web
```

### Client Installation

#### 1. Get Dependencies

```bash
flutter pub get
```

#### 2. Generate Code (if needed)

```bash
# Generate build_runner files
flutter pub run build_runner build
```

### Running the Client App

#### Android
```bash
flutter run -d <device_id>
# For emulator
flutter run
```

#### iOS
```bash
flutter run -d ios
```

#### macOS
```bash
flutter run -d macos
```

#### Windows
```bash
flutter run -d windows
```

#### Linux
```bash
flutter run -d linux
```

#### Web
```bash
flutter run -d chrome
```

### Client Architecture

#### Directory Structure

```
lib/
├── main.dart                 # App entry point
├── app/
│   └── app.dart             # App configuration and routing
├── core/
│   ├── config/
│   │   └── app_config.dart  # Global app configuration
│   └── services/
│       ├── crypto_service.dart      # Cryptographic operations
│       ├── storage_service.dart     # Secure local storage
│       └── network_service.dart     # Backend communication
└── features/
    ├── auth/
    │   └── presentation/
    │       ├── pages/
    │       │   └── onboarding_page.dart
    │       └── widgets/
    │           ├── seed_phrase_display.dart
    │           └── device_key_creation.dart
    └── chat/
        └── presentation/
            ├── pages/
            │   └── chat_page.dart
            ├── widgets/
            │   ├── conversation_list.dart
            │   └── message_thread.dart
            └── models/
                ├── conversation_model.dart
                └── message_model.dart
```

### Client Service Layer

#### CryptoService
- Seed phrase generation (12-word mnemonic)
- Device key pair generation (Ed25519)
- Key derivation from seed (PBKDF2-scaffolded)
- Symmetric encryption (ChaCha20-Poly1305-scaffolded)
- Message signing and verification
- Double Ratchet state management (scaffolded)

#### StorageService
- Platform-specific secure storage:
  - **iOS**: Keychain via flutter_secure_storage
  - **Android**: Android Keystore via flutter_secure_storage
  - **Desktop**: Encrypted files with platform guards
- Seed phrase storage and retrieval
- Device key storage and retrieval
- Generic key-value storage

#### NetworkService
- Backend communication via HTTP/Dio
- QUIC/TCP support (scaffolded with TODO)
- Message sending with encryption (scaffolded)
- Conversation management
- Device registration
- Health check endpoint

### Client Development

#### Running Tests

```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/widget_test.dart

# Run with coverage
flutter test --coverage
```

#### Code Analysis

```bash
# Run analyzer
flutter analyze

# Run linter with specific rules
dart analyze --fatal-infos

# Format code
dart format lib test
```

#### Code Generation

```bash
# Watch for changes and regenerate
flutter pub run build_runner watch
```

### Client Configuration

Edit `lib/core/config/app_config.dart` to modify:
- Backend host and port
- Network timeouts
- Crypto algorithm parameters
- Seed phrase word count

### Client Platform Configuration

#### Android
- `android/app/build.gradle`: App signing and dependencies
- `android/app/src/main/AndroidManifest.xml`: Permissions
- Min SDK: 21, Target SDK: 34

#### iOS
- `ios/Podfile`: Dependency configuration
- `ios/Runner/Info.plist`: App configuration
- Min deployment target: 12.0

### Client Onboarding Flow

1. **Seed Phrase Generation**: User is shown a 12-word seed phrase
   - Must confirm they've stored it safely
   - Can copy to clipboard
   
2. **Device Key Creation**: Automatic generation of device key pair
   - Private key stored in secure storage
   - Public key displayed for sharing/registration
   - Cannot be recovered if lost

3. **Backend Registration**: Device registered with backend
   - Public key sent to backend
   - TODO: Implement registration flow

### Client Chat Features

#### Conversation List
- List of all conversations
- Search functionality
- Last message preview
- Timestamp of last message

#### Message Thread
- Message history for selected conversation
- Send new messages
- Mock data support (TODO: Network integration)
- Message timestamp display

### Client Security Considerations

#### Key Storage
- **iOS**: Keys stored in Keychain with Accessibility.firstAvailable
- **Android**: Keys stored in Android Keystore with AES/GCM encryption
- **Desktop**: Keys stored in encrypted files with platform guards

#### Message Encryption
- TODO: Implement Double Ratchet for forward secrecy
- TODO: Implement message authentication

#### Backend Communication
- TODO: Implement QUIC for performance
- TODO: Implement certificate pinning
- TODO: Implement request signing

---

## Part 2: DarkShield Backend (Rust)

### Backend Features

- **Zero Plaintext Logging**: All encryption-related operations and sensitive data are logged only as hashes or identifiers
- **Libsodium Integration**: Secure cryptographic primitives using proven C library bindings
- **QUIC Protocol**: High-performance connection protocol with TLS 1.3 (TODO: Full implementation)
- **PostgreSQL**: Persistent storage with migrations
- **S3-Compatible Storage**: Supports AWS S3, MinIO, or compatible object storage
- **Axum Web Framework**: Efficient async HTTP server

### Backend Architecture

#### Workspace Structure

The project is organized as a Rust workspace with the following crates:

- **darkshield-types**: Shared types, data models, and error types
- **darkshield-crypto**: Cryptographic operations using libsodium (key agreement, encryption, hashing)
- **darkshield-server**: Main application server (HTTP/QUIC, handlers, database, storage integration)

### Backend Prerequisites

#### Required

- **Rust 1.70+** (Install from https://rustup.rs/)
- **Cargo** (included with Rust)
- **libsodium development libraries**

#### For Local Development

- **Docker & Docker Compose**
- **PostgreSQL 14+** (or use provided Docker setup)
- **MinIO** (or AWS S3 account)

#### System Dependencies

##### macOS
```bash
brew install libsodium pkg-config
```

##### Ubuntu/Debian
```bash
sudo apt-get install libsodium-dev pkg-config build-essential
```

##### Fedora/RHEL
```bash
sudo dnf install libsodium-devel pkg-config gcc
```

### Backend Setup

#### 1. Clone and Configure

```bash
git clone <repository>
cd <repository>
cp .env.example .env
```

#### 2. Start Services (Docker Compose)

The project includes a docker-compose.yml for local development services:

```bash
make up
```

#### 3. Build and Run

```bash
# Build the project
cargo build --release

# Run tests
cargo test --all

# Run the server
make run
```

### Backend Development

#### Available Make Commands

```bash
make help           # Show all available commands
make setup          # Set up environment and start services
make up             # Start Docker services
make down           # Stop Docker services
make logs           # Show Docker logs

make build          # Build the project
make check          # Run cargo check
make test           # Run all tests
make test-crypto    # Run crypto tests only
make fmt            # Format code
make lint           # Run clippy linter
make audit          # Run security audits

make run            # Run the server
make psql           # Connect to PostgreSQL
```

### Backend CI/CD

#### Running Tests

```bash
# Run all tests
cargo test --all

# Run with coverage
cargo tarpaulin --out Html

# Run specific test suite
cargo test -p darkshield-crypto
```

#### Code Quality

```bash
# Check formatting
cargo fmt --all -- --check

# Run linter
cargo clippy --all-targets --all-features -- -D warnings

# Run security audit
cargo audit
```

### Backend Docker Builds

#### Build Backend Image

```bash
docker build -f deployments/docker/Dockerfile.backend -t darkshield/backend:latest .
```

#### Build Proxy Image

```bash
docker build -f deployments/docker/Dockerfile.proxy -t darkshield/proxy:latest deployments/docker
```

### Backend Security Considerations

#### Key Management
- All cryptographic keys are generated and stored securely
- Private keys never leave the server in plaintext
- Public keys are shared with clients for encryption

#### Message Encryption
- All messages are encrypted using libsodium's proven primitives
- Implements forward secrecy with ratcheting protocols
- Supports key agreement with X25519

#### Database Security
- PostgreSQL connections are SSL-encrypted
- Database credentials stored in environment variables
- Sensitive data is encrypted at rest

#### QUIC/TLS Configuration
- TLS 1.3 required for all connections
- Strong cipher suites configured
- Certificate validation enforced

---

## Troubleshooting

### Client: Flutter Doctor Issues
```bash
flutter doctor
# Fix issues according to output
```

### Client: Dependency Issues
```bash
# Clean and reinstall
flutter clean
flutter pub get
```

### Client: Build Issues

**Android:**
```bash
cd android
./gradlew clean
cd ..
```

**iOS:**
```bash
cd ios
rm -rf Pods Podfile.lock
pod install
cd ..
```

### Backend: Rust Build Issues
```bash
# Clean build artifacts
cargo clean

# Check compilation
cargo check

# View detailed error messages
RUST_BACKTRACE=1 cargo build
```

### Backend: Database Connection Issues
```bash
# Check PostgreSQL is running
make logs-postgres

# Connect directly to database
make psql

# Reset database
docker-compose down -v
make up
```

---

## Contributing

### Code Style

1. Follow Dart style guidelines (Flutter)
2. Follow Rust style guidelines (Backend)
3. Run formatters before committing

### Testing Requirements

- All tests must pass before merging
- New features should include tests
- Aim for >80% code coverage

### Pre-commit Checks

**Flutter:**
```bash
dart format lib test
flutter analyze
flutter test
```

**Rust:**
```bash
cargo fmt --all
cargo clippy --all-targets --all-features -- -D warnings
cargo test --all
```

---

## Deployment

### Docker Deployment

Build and push images:
```bash
make docker-build
make docker-push
```

### Kubernetes Deployment

Deploy to Kubernetes cluster:
```bash
make k8s-deploy
```

Monitor deployment:
```bash
make k8s-status
make k8s-logs
```

---

## Future Roadmap

- [ ] Complete Double Ratchet implementation
- [ ] QUIC protocol full support
- [ ] Message read receipts
- [ ] Voice/video call support
- [ ] Message search
- [ ] User presence indicators
- [ ] Message reactions
- [ ] File sharing
- [ ] Mobile push notifications
- [ ] End-to-end video encryption

---

## License

Proprietary - DarkShield Project

---

## Support

For issues and support, please contact the development team.
