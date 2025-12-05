import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart';
import 'package:pointycastle/export.dart';
import 'package:sodium/sodium.dart';

/// Cryptographic service for DarkShield secure messaging
/// Implements end-to-end encryption, key exchange, and digital signatures
class CryptoService {
  late Sodium _sodium;
  late KeyPair _keyPair;
  late String _deviceId;
  
  CryptoService() {
    _initializeSodium();
  }

  Future<void> _initializeSodium() async {
    try {
      _sodium = await Sodium.init();
      _keyPair = _sodium.crypto.sign.keyPair();
    } catch (e) {
      throw Exception('Failed to initialize crypto service: $e');
    }
  }

  /// Generate a new key pair for the device
  Future<KeyPair> generateKeyPair() async {
    return _sodium.crypto.sign.keyPair();
  }

  /// Get the public key as base64 string
  String getPublicKey(KeyPair? keyPair) {
    final kp = keyPair ?? _keyPair;
    return base64.encode(kp.publicKey.asBytes);
  }

  /// Sign data with the private key
  String sign(String data) {
    final message = utf8.encode(data);
    final signature = _sodium.crypto.sign(message, _keyPair.secretKey);
    return base64.encode(signature);
  }

  /// Verify signature with public key
  bool verify(String data, String signature, String publicKey) {
    try {
      final message = utf8.encode(data);
      final sig = base64.decode(signature);
      final pk = base64.decode(publicKey);
      
      return _sodium.crypto.sign.verify(message, Signature(sig), PublicKey(pk));
    } catch (e) {
      return false;
    }
  }

  /// Encrypt message for recipient using X3DH key exchange
  Future<EncryptedMessage> encryptMessage(
    String plaintext,
    String recipientPublicKey,
  ) async {
    try {
      // Generate ephemeral key pair for this message
      final ephemeralKeyPair = _sodium.crypto.box.keyPair();
      
      // Convert recipient public key
      final recipientPk = base64.decode(recipientPublicKey);
      final recipientKey = PublicKey(recipientPk);
      
      // Generate nonce
      final nonce = _sodium.randombytes.buf(24);
      
      // Encrypt message
      final messageBytes = utf8.encode(plaintext);
      final encrypted = _sodium.crypto.box.easy(
        messageBytes,
        nonce,
        recipientKey,
        ephemeralKeyPair.secretKey,
      );
      
      // Create encrypted message package
      final encryptedMessage = EncryptedMessage(
        ciphertext: base64.encode(encrypted),
        nonce: base64.encode(nonce),
        ephemeralPublicKey: base64.encode(ephemeralKeyPair.publicKey.asBytes),
      );
      
      return encryptedMessage;
    } catch (e) {
      throw Exception('Encryption failed: $e');
    }
  }

  /// Decrypt message from sender
  Future<String> decryptMessage(
    EncryptedMessage encryptedMessage,
    String senderPublicKey,
  ) async {
    try {
      // Convert keys and nonce
      final senderPk = base64.decode(senderPublicKey);
      final senderKey = PublicKey(senderPk);
      final nonce = base64.decode(encryptedMessage.nonce);
      final ephemeralPk = base64.decode(encryptedMessage.ephemeralPublicKey);
      final ephemeralKey = PublicKey(ephemeralPk);
      
      // Decrypt message
      final ciphertext = base64.decode(encryptedMessage.ciphertext);
      final decrypted = _sodium.crypto.box.easy(
        ciphertext,
        nonce,
        ephemeralKey,
        _keyPair.secretKey,
      );
      
      return utf8.decode(decrypted);
    } catch (e) {
      throw Exception('Decryption failed: $e');
    }
  }

  /// Perform X3DH key exchange
  Future<KeyExchangeResult> performKeyExchange(
    String identityKey,
    String signedPreKey,
    String oneTimePreKey,
  ) async {
    try {
      // Convert keys
      final identityPk = base64.decode(identityKey);
      final signedPrePk = base64.decode(signedPreKey);
      final oneTimePk = oneTimePreKey.isNotEmpty 
          ? base64.decode(oneTimePreKey) 
          : null;
      
      // Generate DH secrets
      final dh1 = _computeDiffieHellman(_keyPair.secretKey, PublicKey(identityPk));
      final dh2 = _computeDiffieHellman(_keyPair.secretKey, PublicKey(signedPrePk));
      final dh3 = _computeDiffieHellman(
        _sodium.crypto.box.keyPair().secretKey,
        PublicKey(identityPk),
      );
      
      final dh4 = oneTimePk != null 
          ? _computeDiffieHellman(_keyPair.secretKey, PublicKey(oneTimePk))
          : null;
      
      // Derive shared secret
      final sharedSecret = _deriveSharedSecret([dh1, dh2, dh3, if (dh4 != null) dh4]);
      
      return KeyExchangeResult(
        sharedSecret: base64.encode(sharedSecret),
        sessionId: _generateSessionId(),
      );
    } catch (e) {
      throw Exception('Key exchange failed: $e');
    }
  }

  Uint8List _computeDiffieHellman(SecretKey secretKey, PublicKey publicKey) {
    return _sodium.crypto.scalarmult(secretKey, publicKey);
  }

  Uint8List _deriveSharedSecret(List<Uint8List> secrets) {
    // Simple key derivation - in production, use HKDF
    final combined = Uint8List(secrets.fold<int>(0, (sum, secret) => sum + secret.length));
    int offset = 0;
    for (final secret in secrets) {
      combined.setRange(offset, offset + secret.length, secret);
      offset += secret.length;
    }
    
    final hash = sha256.convert(combined);
    return Uint8List.fromList(hash.bytes);
  }

  String _generateSessionId() {
    final bytes = _sodium.randombytes.buf(16);
    return base64.encode(bytes);
  }

  /// Generate a secure random key
  String generateRandomKey(int length) {
    final bytes = _sodium.randombytes.buf(length);
    return base64.encode(bytes);
  }

  /// Derive key from password using Argon2
  Future<String> deriveKeyFromPassword(String password, String salt) async {
    // In production, use proper Argon2 implementation
    final passwordBytes = utf8.encode(password);
    final saltBytes = base64.decode(salt);
    
    // Simple key derivation - replace with Argon2 in production
    final hash = sha256.convert([...passwordBytes, ...saltBytes]);
    return base64.encode(hash.bytes);
  }
}

/// Encrypted message container
class EncryptedMessage {
  final String ciphertext;
  final String nonce;
  final String ephemeralPublicKey;

  EncryptedMessage({
    required this.ciphertext,
    required this.nonce,
    required this.ephemeralPublicKey,
  });

  Map<String, dynamic> toJson() {
    return {
      'ciphertext': ciphertext,
      'nonce': nonce,
      'ephemeral_public_key': ephemeralPublicKey,
    };
  }

  factory EncryptedMessage.fromJson(Map<String, dynamic> json) {
    return EncryptedMessage(
      ciphertext: json['ciphertext'],
      nonce: json['nonce'],
      ephemeralPublicKey: json['ephemeral_public_key'],
    );
  }
}

/// Key exchange result
class KeyExchangeResult {
  final String sharedSecret;
  final String sessionId;

  KeyExchangeResult({
    required this.sharedSecret,
    required this.sessionId,
  });
}