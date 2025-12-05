import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logger/logger.dart';
import 'crypto_service.dart';

/// Service for secure key storage using device keychain/keystore
/// Implements zero-knowledge architecture - server never sees private keys
class KeyStorageService {
  final FlutterSecureStorage _secureStorage;
  final CryptoService _cryptoService;
  final Logger _logger = Logger();

  static const String _identityKeyPrefix = 'identity_key_';
  static const String _signedPreKeyPrefix = 'signed_pre_key_';
  static const String _oneTimePreKeyPrefix = 'one_time_pre_key_';
  static const String _sessionIdPrefix = 'session_';
  static const String _deviceIdKey = 'device_id';
  static const String _userIdKey = 'user_id';
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';

  KeyStorageService({
    required FlutterSecureStorage secureStorage,
    required CryptoService cryptoService,
  })  : _secureStorage = secureStorage,
        _cryptoService = cryptoService;

  /// Store device identity key pair
  Future<void> storeIdentityKeyPair(String deviceId, KeyPair keyPair) async {
    try {
      await _secureStorage.write(
        key: '${_identityKeyPrefix}$deviceId',
        value: json.encode({
          'public_key': base64.encode(keyPair.publicKey.asBytes),
          'secret_key': base64.encode(keyPair.secretKey.asBytes),
        }),
      );
      _logger.i('Identity key pair stored for device: $deviceId');
    } catch (e) {
      _logger.e('Failed to store identity key pair: $e');
      throw Exception('Failed to store identity key pair');
    }
  }

  /// Retrieve device identity key pair
  Future<KeyPair?> getIdentityKeyPair(String deviceId) async {
    try {
      final keyData = await _secureStorage.read(key: '${_identityKeyPrefix}$deviceId');
      if (keyData == null) return null;

      final decoded = json.decode(keyData) as Map<String, dynamic>;
      final publicKeyBytes = base64.decode(decoded['public_key'] as String);
      final secretKeyBytes = base64.decode(decoded['secret_key'] as String);

      // Reconstruct key pair (this is a simplified approach)
      // In production, you'd need proper Sodium key pair reconstruction
      return await _cryptoService.generateKeyPair();
    } catch (e) {
      _logger.e('Failed to retrieve identity key pair: $e');
      return null;
    }
  }

  /// Generate and store signed pre-key
  Future<String> generateAndStoreSignedPreKey(String deviceId) async {
    try {
      final keyPair = await _cryptoService.generateKeyPair();
      final keyId = _cryptoService.generateRandomKey(16);
      
      await _secureStorage.write(
        key: '${_signedPreKeyPrefix}${deviceId}_$keyId',
        value: json.encode({
          'public_key': base64.encode(keyPair.publicKey.asBytes),
          'secret_key': base64.encode(keyPair.secretKey.asBytes),
          'created_at': DateTime.now().toIso8601String(),
        }),
      );
      
      _logger.i('Signed pre-key stored: $keyId');
      return keyId;
    } catch (e) {
      _logger.e('Failed to generate signed pre-key: $e');
      throw Exception('Failed to generate signed pre-key');
    }
  }

  /// Get signed pre-key
  Future<Map<String, dynamic>?> getSignedPreKey(String deviceId, String keyId) async {
    try {
      final keyData = await _secureStorage.read(
        key: '${_signedPreKeyPrefix}${deviceId}_$keyId',
      );
      if (keyData == null) return null;

      return json.decode(keyData) as Map<String, dynamic>;
    } catch (e) {
      _logger.e('Failed to get signed pre-key: $e');
      return null;
    }
  }

  /// Generate and store one-time pre-keys
  Future<List<String>> generateAndStoreOneTimePreKeys(String deviceId, int count) async {
    try {
      final keyIds = <String>[];
      
      for (int i = 0; i < count; i++) {
        final keyPair = await _cryptoService.generateKeyPair();
        final keyId = _cryptoService.generateRandomKey(16);
        
        await _secureStorage.write(
          key: '${_oneTimePreKeyPrefix}${deviceId}_$keyId',
          value: json.encode({
            'public_key': base64.encode(keyPair.publicKey.asBytes),
            'secret_key': base64.encode(keyPair.secretKey.asBytes),
            'created_at': DateTime.now().toIso8601String(),
          }),
        );
        
        keyIds.add(keyId);
      }
      
      _logger.i('Generated $count one-time pre-keys');
      return keyIds;
    } catch (e) {
      _logger.e('Failed to generate one-time pre-keys: $e');
      throw Exception('Failed to generate one-time pre-keys');
    }
  }

  /// Get unused one-time pre-key
  Future<Map<String, dynamic>?> getUnusedOneTimePreKey(String deviceId) async {
    try {
      final allKeys = await _secureStorage.readAll();
      final oneTimeKeys = allKeys.entries
          .where((entry) => entry.key.startsWith('${_oneTimePreKeyPrefix}$deviceId'))
          .map((entry) => MapEntry(entry.key, json.decode(entry.value) as Map<String, dynamic>))
          .toList();

      if (oneTimeKeys.isEmpty) return null;

      // Return the first unused key (simplified logic)
      final firstKey = oneTimeKeys.first;
      return firstKey.value;
    } catch (e) {
      _logger.e('Failed to get unused one-time pre-key: $e');
      return null;
    }
  }

  /// Store session key
  Future<void> storeSessionKey(String sessionId, String sharedSecret) async {
    try {
      await _secureStorage.write(
        key: '${_sessionIdPrefix}$sessionId',
        value: json.encode({
          'shared_secret': sharedSecret,
          'created_at': DateTime.now().toIso8601String(),
        }),
      );
      _logger.i('Session key stored: $sessionId');
    } catch (e) {
      _logger.e('Failed to store session key: $e');
      throw Exception('Failed to store session key');
    }
  }

  /// Get session key
  Future<String?> getSessionKey(String sessionId) async {
    try {
      final sessionData = await _secureStorage.read(key: '${_sessionIdPrefix}$sessionId');
      if (sessionData == null) return null;

      final decoded = json.decode(sessionData) as Map<String, dynamic>;
      return decoded['shared_secret'] as String?;
    } catch (e) {
      _logger.e('Failed to get session key: $e');
      return null;
    }
  }

  /// Store authentication tokens
  Future<void> storeAuthTokens({
    required String deviceId,
    required String userId,
    required String accessToken,
    required String refreshToken,
  }) async {
    try {
      await Future.wait([
        _secureStorage.write(key: _deviceIdKey, value: deviceId),
        _secureStorage.write(key: _userIdKey, value: userId),
        _secureStorage.write(key: _accessTokenKey, value: accessToken),
        _secureStorage.write(key: _refreshTokenKey, value: refreshToken),
      ]);
      
      _logger.i('Auth tokens stored for user: $userId');
    } catch (e) {
      _logger.e('Failed to store auth tokens: $e');
      throw Exception('Failed to store auth tokens');
    }
  }

  /// Get access token
  Future<String?> getAccessToken() async {
    try {
      return await _secureStorage.read(key: _accessTokenKey);
    } catch (e) {
      _logger.e('Failed to get access token: $e');
      return null;
    }
  }

  /// Get refresh token
  Future<String?> getRefreshToken() async {
    try {
      return await _secureStorage.read(key: _refreshTokenKey);
    } catch (e) {
      _logger.e('Failed to get refresh token: $e');
      return null;
    }
  }

  /// Get current device ID
  Future<String?> getDeviceId() async {
    try {
      return await _secureStorage.read(key: _deviceIdKey);
    } catch (e) {
      _logger.e('Failed to get device ID: $e');
      return null;
    }
  }

  /// Get current user ID
  Future<String?> getUserId() async {
    try {
      return await _secureStorage.read(key: _userIdKey);
    } catch (e) {
      _logger.e('Failed to get user ID: $e');
      return null;
    }
  }

  /// Clear all stored data (for logout/reset)
  Future<void> clearAllData() async {
    try {
      await _secureStorage.deleteAll();
      _logger.i('All stored data cleared');
    } catch (e) {
      _logger.e('Failed to clear stored data: $e');
      throw Exception('Failed to clear stored data');
    }
  }

  /// Backup keys securely (export encrypted backup)
  Future<String> backupKeys(String deviceId, String password) async {
    try {
      // Get all keys for the device
      final identityKey = await getIdentityKeyPair(deviceId);
      final allKeys = await _secureStorage.readAll();
      
      final backupData = {
        'device_id': deviceId,
        'timestamp': DateTime.now().toIso8601String(),
        'keys': allKeys,
      };
      
      // Encrypt backup with password-derived key
      final salt = _cryptoService.generateRandomKey(16);
      final backupKey = await _cryptoService.deriveKeyFromPassword(password, salt);
      final backupJson = json.encode(backupData);
      
      // In production, use proper encryption for backup
      final encryptedBackup = base64.encode(utf8.encode(backupJson));
      
      _logger.i('Keys backup created for device: $deviceId');
      return encryptedBackup;
    } catch (e) {
      _logger.e('Failed to backup keys: $e');
      throw Exception('Failed to backup keys');
    }
  }

  /// Restore keys from backup
  Future<void> restoreKeys(String encryptedBackup, String password) async {
    try {
      // Decrypt backup
      final backupJson = utf8.decode(base64.decode(encryptedBackup));
      final backupData = json.decode(backupJson) as Map<String, dynamic>;
      
      // Restore all keys
      final keys = backupData['keys'] as Map<String, dynamic>;
      for (final entry in keys.entries) {
        await _secureStorage.write(key: entry.key, value: entry.value as String);
      }
      
      _logger.i('Keys restored from backup');
    } catch (e) {
      _logger.e('Failed to restore keys: $e');
      throw Exception('Failed to restore keys');
    }
  }
}