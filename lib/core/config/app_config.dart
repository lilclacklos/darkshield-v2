class AppConfig {
  static const String appName = 'DarkShield';
  static const String appVersion = '1.0.0';

  // Backend Configuration
  static const String backendHost = 'localhost';
  static const int backendPort = 5000;
  static const Duration networkTimeout = Duration(seconds: 30);

  // Crypto Configuration
  static const int seedPhraseLength = 12;
  static const String encryptionAlgorithm = 'ChaCha20-Poly1305';

  // Storage Configuration
  static const String storagePrefix = 'darkshield_';
}
