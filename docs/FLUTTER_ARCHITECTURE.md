# DarkShield Flutter Client Architecture

## Overview

The DarkShield Flutter client is a multi-platform secure messaging application built with Flutter. It implements end-to-end encryption with seed phrase-based key management and secure local storage across all platforms.

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      Presentation Layer                      │
│  ┌──────────────────┐  ┌──────────────────┐                 │
│  │   Onboarding     │  │     Chat         │                 │
│  │   (Auth)         │  │   (Messaging)    │                 │
│  └──────────────────┘  └──────────────────┘                 │
└─────────────────────────────────────────────────────────────┘
                             │
┌─────────────────────────────────────────────────────────────┐
│                    Business Logic Layer                      │
│  ┌──────────────────┐  ┌──────────────────┐                 │
│  │  CryptoService   │  │  NetworkService  │                 │
│  │  StorageService  │  │                  │                 │
│  └──────────────────┘  └──────────────────┘                 │
└─────────────────────────────────────────────────────────────┘
                             │
┌─────────────────────────────────────────────────────────────┐
│                 Platform Layer (Flutter/Dart)               │
│  ┌──────────────────────────────────────────────────────┐   │
│  │  flutter_secure_storage (iOS Keychain, Android KS)  │   │
│  │  flutter_sodium (libsodium bindings - TODO)         │   │
│  │  dio (HTTP networking)                              │   │
│  │  sqflite (SQLite database)                          │   │
│  └──────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
```

## Core Services

### 1. CryptoService

**Responsibility**: Handle all cryptographic operations and key management.

**Key Methods**:
- `generateSeedPhrase(wordCount)`: Generate BIP39 mnemonic
- `generateDeviceKeyPair()`: Generate Ed25519 key pair
- `deriveKeysFromSeed(seedPhrase)`: Derive keys using PBKDF2
- `encryptSymmetric(plaintext, key)`: Encrypt with ChaCha20-Poly1305
- `decryptSymmetric(ciphertext, key)`: Decrypt with ChaCha20-Poly1305
- `sign(data, privateKey)`: Sign data with Ed25519
- `verify(data, signature, publicKey)`: Verify Ed25519 signature
- `initializeDoubleRatchet(conversationId, sharedSecret)`: Initialize DR state

**Implementation Status**:
- ✅ Placeholder implementations complete
- 🔄 TODO: Integrate flutter_sodium for actual crypto
- 🔄 TODO: Implement Double Ratchet algorithm
- 🔄 TODO: Implement PBKDF2 key derivation
- 🔄 TODO: Implement BIP39 mnemonic

**Double Ratchet Scaffold** (TODO):
```dart
// Placeholder state structure
{
  'ratchet_$conversationId': {
    'chainKey': String,           // Current chain key
    'messageNumber': int,          // Message counter
    'previousChainLength': int,    // For out-of-order messages
    'rootKey': String,             // Root key for ratchet
    'DHs': String,                 // Sender's DH key (TODO)
    'DHr': String,                 // Receiver's DH key (TODO)
    'messageKeys': {},             // Cached message keys
  }
}
```

### 2. StorageService

**Responsibility**: Provide secure, platform-specific key-value storage.

**Key Methods**:
- `init()`: Initialize storage service
- `setSeedPhrase(seedPhrase)`: Store seed securely
- `getSeedPhrase()`: Retrieve seed
- `setDevicePrivateKey(key)`: Store private key
- `getDevicePrivateKey()`: Retrieve private key
- `setDevicePublicKey(key)`: Store public key
- `getDevicePublicKey()`: Retrieve public key
- `set(key, value)`: Generic key-value store
- `get(key)`: Generic key-value retrieve
- `delete(key)`: Delete a key
- `clear()`: Clear all data

**Platform-Specific Implementation**:

**iOS/macOS**:
```swift
// Uses iOS Keychain via flutter_secure_storage
IOSOptions(
  accessibility: KeychainAccessibility.first_available
)
```

**Android**:
```kotlin
// Uses Android Keystore via flutter_secure_storage
AndroidOptions(
  keyCipherAlgorithm: 'RSA/ECB/PKCS1Padding',
  storageCipherAlgorithm: 'AES/GCM/NoPadding',
  encryptedSharedPreferences: true
)
```

**Desktop (Windows/Linux)**:
```dart
// TODO: Implement encrypted file-based storage
// Store in app documents directory with file-based encryption
```

**Web**:
```dart
// TODO: Use browser's localStorage/sessionStorage
// Or IndexedDB for structured storage
```

### 3. NetworkService

**Responsibility**: Handle all backend communication and protocol management.

**Key Methods**:
- `sendMessage(conversationId, content, senderPublicKey)`: Send encrypted message
- `getMessages(conversationId)`: Retrieve conversation messages
- `createConversation(name, participantPublicKeys)`: Create new conversation
- `getConversations(userPublicKey)`: Get user's conversations
- `registerDevice(devicePublicKey, deviceName)`: Register device with backend
- `healthCheck()`: Verify backend connectivity

**Protocol Support**:
- ✅ HTTP/Dio (implemented)
- 🔄 TODO: QUIC via dart:ffi
- 🔄 TODO: TCP fallback
- 🔄 TODO: Connection pooling

**Error Handling**:
- Automatic retry with exponential backoff (TODO)
- Fallback to secondary protocol (TODO)
- Request queue during offline (TODO)

## Feature Architecture

### Authentication & Onboarding

**User Flow**:
1. User opens app
2. `AppRouter` checks if user has seed phrase stored
3. If not, show `OnboardingPage`
4. Step 1: Display 12-word seed phrase
   - User must confirm they've stored it
   - Can copy to clipboard
5. Step 2: Generate and display device keys
   - Private key stored securely
   - Public key displayed
6. Complete: Navigate to `ChatPage`

**State Management**:
- Stored in `StorageService`
- Verified via `AppRouter` on app start
- TODO: Seed recovery flow

### Chat Feature

**Data Models**:

```dart
// Conversation
ConversationModel {
  String id;                    // Unique conversation ID
  String name;                  // Display name
  String lastMessage;           // Last message preview
  DateTime lastMessageTime;     // Timestamp
  List<String> participants;    // Participant list
}

// Message
MessageModel {
  String id;                    // Unique message ID
  String conversationId;        // Parent conversation
  String senderName;            // Sender display name
  String content;               // Message content
  DateTime timestamp;           // When sent
  bool isSent;                  // Direction indicator
}
```

**UI Components**:
- `ConversationList`: Sidebar with conversation list
- `MessageThread`: Main view with message history
- Search and filtering (TODO)

**Message Flow**:
```
User Input
    ↓
ChatPage State
    ↓
MessageThread.sendMessage()
    ↓
CryptoService.sign(content, privateKey) [TODO: encrypt with DR]
    ↓
NetworkService.sendMessage()
    ↓
Backend
    ↓
NetworkService.getMessages() [polling/websocket TODO]
    ↓
CryptoService.verify(signature) [TODO: decrypt with DR]
    ↓
MessageThread display
```

## State Management

**Provider Pattern** (currently implemented):
- Services injected via `MultiProvider`
- Screens access services via `Provider.of()` or `context.read()`
- Simple and effective for this architecture

**Future Enhancements**:
- Consider `StateNotifier` for complex state
- Riverpod migration for compile-time safety
- Consider MVVM for cleaner separation

## Data Flow

### Seed Phrase Storage Flow

```
User Input (12 words)
    ↓
CryptoService.generateSeedPhrase()  [mnemonic, TODO: BIP39]
    ↓
OnboardingPage displays words
    ↓
User confirms
    ↓
StorageService.setSeedPhrase()
    ↓
SecureStorage backend:
  - iOS Keychain
  - Android Keystore
  - Desktop encrypted file
```

### Message Sending Flow

```
User types message in ChatPage
    ↓
MessageThread.sendMessage()
    ↓
CryptoService.sign() [TODO: encrypt with Double Ratchet]
    ↓
NetworkService.sendMessage()
    ↓
Dio HTTP POST to /api/messages/send
    ↓
Backend processes and stores
```

### Message Receiving Flow

```
Poll backend [TODO: WebSocket/SSE]
    ↓
NetworkService.getMessages()
    ↓
Dio HTTP GET from /api/messages/conversation/:id
    ↓
CryptoService.verify() [TODO: decrypt with Double Ratchet]
    ↓
Display in MessageThread
```

## Platform-Specific Considerations

### iOS
- Uses AVFoundation for any future media
- Keychain integration via flutter_secure_storage
- App Groups for multi-target communication (TODO)
- Requires valid provisioning profile

### Android
- Uses Android Keystore for secure key storage
- Requires Android 5.1+ for proper Keystore support
- Uses SharedPreferences with encryption
- Requires INTERNET permission in AndroidManifest

### macOS
- Similar to iOS with Keychain
- Can access system APIs via platform channels (TODO)
- Requires notarization for release

### Windows
- File-based storage in AppData
- Uses platform channels for any system integration (TODO)
- Requires Visual C++ runtime

### Linux
- File-based storage in XDG_DATA_HOME
- Uses platform channels for system integration (TODO)
- Requires GTK for UI

### Web
- Browser storage limitations
- IndexedDB for persistence (TODO)
- WASM for crypto operations (TODO)
- CORS considerations for backend

## Error Handling

**Service-Level**:
```dart
try {
  // operation
} catch (e) {
  _logger.e('Failed to do something: $e');
  rethrow;  // Let caller handle
}
```

**UI-Level**:
```dart
try {
  await someService.doSomething();
} catch (e) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red)
  );
}
```

**Network-Level**:
- TODO: Implement exponential backoff
- TODO: Implement request queuing during offline
- TODO: Implement connection state tracking

## Security

### Key Management
- Seeds and private keys NEVER stored in plaintext
- Always use platform-specific secure storage
- Keys never logged or exposed in debug info

### Message Encryption
- TODO: Implement Double Ratchet for perfect forward secrecy
- TODO: Implement message authentication
- TODO: Implement replay protection

### Network Security
- TODO: Implement certificate pinning
- TODO: Implement request signing
- TODO: Implement timestamp validation

## Dependencies

**Core**:
- `flutter`: Framework
- `provider`: State management

**Crypto** (TODO integration):
- `flutter_sodium`: libsodium bindings
- `pointycastle`: Bouncy Castle Dart port

**Storage**:
- `flutter_secure_storage`: Secure key-value storage
- `sqflite`: SQLite database
- `path_provider`: Platform-specific paths

**Networking**:
- `dio`: HTTP client
- `http`: Fallback HTTP client

**Serialization**:
- `json_serializable`: JSON codegen
- `freezed_annotation`: Immutable data classes

**Utilities**:
- `uuid`: UUID generation
- `intl`: Internationalization
- `logger`: Structured logging

## Testing

### Unit Tests
- Service classes (Crypto, Storage, Network)
- Model classes (serialization)
- Utility functions

### Widget Tests
- Individual screen components
- User interactions
- State changes

### Integration Tests (TODO)
- Full user flows
- Backend integration
- Real database operations

## Future Enhancements

### Phase 1 (Current)
- ✅ Multi-platform support
- ✅ Seed phrase generation
- ✅ Device key creation
- ✅ Secure storage
- ✅ Basic chat UI with mock data

### Phase 2 (TODO)
- 🔄 Double Ratchet encryption
- 🔄 QUIC protocol support
- 🔄 Message search
- 🔄 User presence

### Phase 3 (TODO)
- 🔄 Voice/video calls
- 🔄 File sharing
- 🔄 Group chat features
- 🔄 Read receipts

### Phase 4 (TODO)
- 🔄 End-to-end backup
- 🔄 Multi-device sync
- 🔄 Message reactions
- 🔄 User profiles

## Development Guidelines

### Code Organization
- Services: Business logic, reusable across app
- Features: UI and feature-specific logic
- Models: Data classes with serialization
- Widgets: Reusable UI components

### Naming Conventions
- Classes: PascalCase
- Methods: camelCase
- Constants: camelCase
- Private: Leading underscore
- Files: snake_case

### Code Quality
- Run `flutter analyze` before commits
- Run `flutter test` for coverage
- Format with `dart format`
- Document complex logic

### Branch Strategy
- `main`: Production releases
- `develop`: Integration branch
- `feat/*`: Feature branches
- `fix/*`: Bug fix branches
