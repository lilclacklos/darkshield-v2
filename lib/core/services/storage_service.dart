import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:logger/logger.dart';
import '../config/app_config.dart';

class StorageService {
  late final FlutterSecureStorage _secureStorage;
  late final Logger _logger;
  late String _appDocsPath;

  StorageService() {
    _secureStorage = const FlutterSecureStorage(
      aOptions: AndroidOptions(
        encryptedSharedPreferences: true,
      ),
    );
    _logger = Logger();
  }

  /// Initialize the storage service
  Future<void> init() async {
    try {
      final docDir = await getApplicationDocumentsDirectory();
      _appDocsPath = docDir.path;
      _logger.i('Storage service initialized: $_appDocsPath');
    } catch (e) {
      _logger.e('Failed to initialize storage service: $e');
      rethrow;
    }
  }

  /// Store seed phrase securely
  Future<void> setSeedPhrase(String seedPhrase) async {
    try {
      final key = '${AppConfig.storagePrefix}seed_phrase';
      await _secureStorage.write(key: key, value: seedPhrase);
      _logger.i('Seed phrase stored securely');
    } catch (e) {
      _logger.e('Failed to store seed phrase: $e');
      rethrow;
    }
  }

  /// Retrieve seed phrase
  Future<String?> getSeedPhrase() async {
    try {
      final key = '${AppConfig.storagePrefix}seed_phrase';
      final seedPhrase = await _secureStorage.read(key: key);
      return seedPhrase;
    } catch (e) {
      _logger.e('Failed to retrieve seed phrase: $e');
      return null;
    }
  }

  /// Store device private key
  Future<void> setDevicePrivateKey(String privateKey) async {
    try {
      final key = '${AppConfig.storagePrefix}device_private_key';
      await _secureStorage.write(key: key, value: privateKey);
      _logger.i('Device private key stored securely');
    } catch (e) {
      _logger.e('Failed to store device private key: $e');
      rethrow;
    }
  }

  /// Retrieve device private key
  Future<String?> getDevicePrivateKey() async {
    try {
      final key = '${AppConfig.storagePrefix}device_private_key';
      return await _secureStorage.read(key: key);
    } catch (e) {
      _logger.e('Failed to retrieve device private key: $e');
      return null;
    }
  }

  /// Store device public key
  Future<void> setDevicePublicKey(String publicKey) async {
    try {
      final key = '${AppConfig.storagePrefix}device_public_key';
      await _secureStorage.write(key: key, value: publicKey);
      _logger.i('Device public key stored securely');
    } catch (e) {
      _logger.e('Failed to store device public key: $e');
      rethrow;
    }
  }

  /// Retrieve device public key
  Future<String?> getDevicePublicKey() async {
    try {
      final key = '${AppConfig.storagePrefix}device_public_key';
      return await _secureStorage.read(key: key);
    } catch (e) {
      _logger.e('Failed to retrieve device public key: $e');
      return null;
    }
  }

  /// Store a generic key-value pair
  Future<void> set(String key, String value) async {
    try {
      final prefixedKey = '${AppConfig.storagePrefix}$key';
      await _secureStorage.write(key: prefixedKey, value: value);
    } catch (e) {
      _logger.e('Failed to store value for key $key: $e');
      rethrow;
    }
  }

  /// Retrieve a generic key-value pair
  Future<String?> get(String key) async {
    try {
      final prefixedKey = '${AppConfig.storagePrefix}$key';
      return await _secureStorage.read(key: prefixedKey);
    } catch (e) {
      _logger.e('Failed to retrieve value for key $key: $e');
      return null;
    }
  }

  /// Delete a key
  Future<void> delete(String key) async {
    try {
      final prefixedKey = '${AppConfig.storagePrefix}$key';
      await _secureStorage.delete(key: prefixedKey);
      _logger.i('Deleted key: $key');
    } catch (e) {
      _logger.e('Failed to delete key $key: $e');
      rethrow;
    }
  }

  /// Clear all stored data
  Future<void> clear() async {
    try {
      await _secureStorage.deleteAll();
      _logger.i('Cleared all stored data');
    } catch (e) {
      _logger.e('Failed to clear storage: $e');
      rethrow;
    }
  }
}
