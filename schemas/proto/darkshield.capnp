@0x85133b0dc8a516c1;

# DarkShield Secure Messaging Protocol
# Implements STRIDE security mitigations and zero-knowledge architecture

# =============================================================================
# Core Types
# =============================================================================

# Message priority levels
enum MessagePriority {
  low @0;
  normal @1;
  high @2;
  urgent @3;
}

# Message types for routing and processing
enum MessageType {
  text @0;
  image @1;
  file @2;
  voice @3;
  video @4;
  location @5;
  contact @6;
  system @7;
  keyExchange @8;
  readReceipt @9;
  deliveryReceipt @10;
  typingIndicator @11;
}

# Encryption algorithms
enum EncryptionAlgorithm {
  aes256Gcm @0;
  chacha20Poly1305 @1;
  xchacha20Poly1305 @2;
}

# Key exchange protocols
enum KeyExchangeProtocol {
  x3dh @0;
  signal @1;
  noise @2;
}

# Device types
enum DeviceType {
  mobile @0;
  desktop @1;
  web @2;
  server @3;
}

# Platforms
enum Platform {
  ios @0;
  android @1;
  windows @2;
  macos @3;
  linux @4;
  web @5;
}

# Delivery status
enum DeliveryStatus {
  queued @0;
  delivered @1;
  failed @2;
}

# =============================================================================
# Core Message Structures
# =============================================================================

# Encrypted message envelope with comprehensive security features
struct EncryptedMessageEnvelope {
  # Message header for routing and processing
  header @0 : MessageHeader;
  
  # Encrypted payload content
  payload @1 : EncryptedPayload;
  
  # Authentication tag for integrity verification
  authenticationTag @2 : Data;
  
  # Sender signature for non-repudiation
  senderSignature @3 : Data;
}

# Message header containing metadata and routing information
struct MessageHeader {
  # Unique message identifier (UUID v4)
  messageId @0 : Text;
  
  # Sender's device identifier
  senderDeviceId @1 : Text;
  
  # Recipient's device identifier
  recipientDeviceId @2 : Text;
  
  # Message type for routing
  messageType @3 : MessageType;
  
  # Protocol version for compatibility
  protocolVersion @4 : Text;
  
  # Creation timestamp
  createdAt @5 : Timestamp;
  
  # Expiration timestamp (for self-destructing messages)
  expiresAt @6 : Timestamp;
  
  # Encryption algorithm used
  encryptionAlgorithm @7 : EncryptionAlgorithm;
  
  # Key exchange protocol used
  keyExchangeProtocol @8 : KeyExchangeProtocol;
  
  # Message priority
  priority @9 : MessagePriority;
  
  # Hop count for anti-loop protection
  hopCount @10 : UInt32;
  
  # Optional routing metadata
  routingMetadata @11 : map(Text, Text);
}

# Encrypted payload with all necessary cryptographic components
struct EncryptedPayload {
  # Initialization vector or nonce
  nonce @0 : Data;
  
  # Encrypted message content
  ciphertext @1 : Data;
  
  # Additional authenticated data
  aad @2 : Data;
  
  # Key identifier for decryption
  keyId @3 : Text;
  
  # Compression algorithm used
  compression @4 : CompressionAlgorithm;
}

# =============================================================================
# Key Exchange Structures
# =============================================================================

# Key exchange message for establishing secure channels
struct KeyExchangeMessage {
  # Exchange type
  exchangeType @0 : ExchangeType;
  
  # Session identifier
  sessionId @1 : Text;
  
  # Participant identifiers
  initiatorId @2 : Text;
  responderId @3 : Text;
  
  # Cryptographic material (union)
  keyMaterial @4 : union {
    x3dhInit @5 : X3DHInitMessage;
    x3dhResponse @6 : X3DHResponseMessage;
    doubleRatchet @7 : DoubleRatchetMessage;
  }
  
  # Message timestamp
  timestamp @8 : Timestamp;
  
  # Signature for authenticity
  signature @9 : Data;
}

# X3DH initialization message
struct X3DHInitMessage {
  # Identity key
  identityKey @0 : Data;
  
  # Signed pre-key
  signedPreKey @1 : Data;
  
  # Signed pre-key signature
  signedPreKeySignature @2 : Data;
  
  # One-time pre-key
  oneTimePreKey @3 : Data;
  
  # Ephemeral key
  ephemeralKey @4 : Data;
}

# X3DH response message
struct X3DHResponseMessage {
  # Identity key
  identityKey @0 : Data;
  
  # Signed pre-key
  signedPreKey @1 : Data;
  
  # Ephemeral key
  ephemeralKey @2 : Data;
}

# Double Ratchet message
struct DoubleRatchetMessage {
  # Header public key
  headerPublicKey @0 : Data;
  
  # Chain key (encrypted)
  chainKey @1 : Data;
  
  # Message number in chain
  messageNumber @2 : UInt32;
  
  # Previous chain length
  previousChainLength @3 : UInt32;
  
  # Encrypted message content
  encryptedContent @4 : Data;
}

# =============================================================================
# Device Registration Structures
# =============================================================================

# Device registration request with zero-knowledge proof
struct DeviceRegistrationRequest {
  # Device information
  deviceInfo @0 : DeviceInfo;
  
  # Public keys
  identityPublicKey @1 : Data;
  signedPrePublicKey @2 : Data;
  signedPrePublicKeySignature @3 : Data;
  oneTimePreKeys @4 : list(OneTimePreKey);
  
  # Device attestation
  attestation @5 : DeviceAttestation;
  
  # Registration timestamp
  timestamp @6 : Timestamp;
  
  # Signature of entire request
  signature @7 : Data;
}

# Device information and capabilities
struct DeviceInfo {
  deviceId @0 : Text;
  deviceType @1 : DeviceType;
  platform @2 : Platform;
  model @3 : Text;
  osVersion @4 : Text;
  appVersion @5 : Text;
  capabilities @6 : map(Text, Text);
}

# One-time pre-key for key exchange
struct OneTimePreKey {
  keyId @0 : Data;
  publicKey @1 : Data;
}

# Device attestation for authenticity verification
struct DeviceAttestation {
  attestationType @0 : Text;
  attestationData @1 : Data;
  certificateChain @2 : Data;
}

# =============================================================================
# Response Messages
# =============================================================================

# Device registration response
struct DeviceRegistrationResponse {
  deviceId @0 : Text;
  userId @1 : Text;
  accessToken @2 : Text;
  refreshToken @3 : Text;
  expiresIn @4 : Int64;
  serverPublicKey @5 : Data;
}

# Message delivery response
struct MessageDeliveryResponse {
  messageId @0 : Text;
  timestamp @1 : Timestamp;
  status @2 : DeliveryStatus;
}

# Message retrieval request
struct MessageRetrievalRequest {
  deviceId @0 : Text;
  limit @1 : UInt32;
  before @2 : Timestamp;
  after @3 : Timestamp;
}

# Message retrieval response
struct MessageRetrievalResponse {
  messages @0 : list(EncryptedMessageEnvelope);
  hasMore @1 : Bool;
}

# =============================================================================
# Supporting Types
# =============================================================================

# Exchange types for key exchange protocol
enum ExchangeType {
  init @0;
  response @1;
  confirm @2;
  error @3;
}

# Compression algorithms
enum CompressionAlgorithm {
  none @0;
  zlib @1;
  lz4 @2;
  zstd @3;
}

# =============================================================================
# Interface Definitions (for RPC)
# =============================================================================

interface CryptoService {
  # Register a new device
  registerDevice @0 (request : DeviceRegistrationRequest) 
                 -> (response : DeviceRegistrationResponse);
  
  # Perform key exchange
  keyExchange @1 (request : KeyExchangeMessage) 
               -> (response : KeyExchangeMessage);
  
  # Send encrypted message
  sendMessage @2 (request : EncryptedMessageEnvelope) 
               -> (response : MessageDeliveryResponse);
  
  # Retrieve messages
  retrieveMessages @3 (request : MessageRetrievalRequest) 
                    -> (response : MessageRetrievalResponse);
}

# =============================================================================
# Security Annotations
# =============================================================================

# Security annotation for STRIDE mitigation tracking
annotation SecurityAnnotation @0x91b7f1a3c8d5e2f4 {
  # STRIDE category being mitigated
  strideCategory @0 : Text;
  
  # Description of mitigation
  description @1 : Text;
  
  # Implementation details
  implementation @2 : Text;
  
  # Verification method
  verification @3 : Text;
}

# Apply security annotations to key structures
$SecurityAnnotation.id = 0x91b7f1a3c8d5e2f4;

# Example usage (in actual implementation):
# $SecurityAnnotation(strideCategory = "Spoofing", 
#                    description = "Device attestation prevents device spoofing",
#                    implementation = "WebAuthn/TPM attestation",
#                    verification = "Certificate chain validation")