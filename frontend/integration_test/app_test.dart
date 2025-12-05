import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:darkshield_mobile/main.dart' as app;
import 'package:darkshield_mobile/services/crypto_service.dart';
import 'package:darkshield_mobile/services/key_storage_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('DarkShield End-to-End Tests', () {
    late CryptoService cryptoService;
    late KeyStorageService keyStorageService;

    setUpAll(() async {
      cryptoService = CryptoService();
      keyStorageService = KeyStorageService(
        secureStorage: const FlutterSecureStorage(),
        cryptoService: cryptoService,
      );
    });

    tearDownAll(() async {
      // Clean up test data
      await keyStorageService.clearAllData();
    });

    testWidgets('Complete app initialization flow', (WidgetTester tester) async {
      // Start the app
      app.main();
      await tester.pumpAndSettle();

      // Verify we're on the auth screen initially
      expect(find.byType(AuthScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      // Wait for initialization
      await tester.pumpAndSettle(Duration(seconds: 3));
    });

    testWidgets('Device registration and key generation', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Test crypto service initialization
      await cryptoService._initializeSodium();
      
      // Generate test key pair
      final testKeyPair = await cryptoService.generateKeyPair();
      expect(testKeyPair.publicKey.asBytes, isNotEmpty);
      expect(testKeyPair.secretKey.asBytes, isNotEmpty);

      // Test key storage
      final testDeviceId = 'test-device-123';
      await keyStorageService.storeIdentityKeyPair(testDeviceId, testKeyPair);
      
      final retrievedKeyPair = await keyStorageService.getIdentityKeyPair(testDeviceId);
      expect(retrievedKeyPair, isNotNull);
    });

    testWidgets('Message encryption and decryption flow', (WidgetTester tester) async {
      // Initialize crypto service
      await cryptoService._initializeSodium();
      
      // Generate sender and recipient key pairs
      final senderKeyPair = await cryptoService.generateKeyPair();
      final recipientKeyPair = await cryptoService.generateKeyPair();
      
      final recipientPublicKey = cryptoService.getPublicKey(recipientKeyPair);
      final senderPublicKey = cryptoService.getPublicKey(senderKeyPair);
      
      // Test message encryption
      final plaintextMessage = 'Hello, DarkShield!';
      final encryptedMessage = await cryptoService.encryptMessage(
        plaintextMessage,
        recipientPublicKey,
      );
      
      expect(encryptedMessage.ciphertext, isNotEmpty);
      expect(encryptedMessage.nonce, isNotEmpty);
      expect(encryptedMessage.ephemeralPublicKey, isNotEmpty);
      
      // Test message decryption
      final decryptedMessage = await cryptoService.decryptMessage(
        encryptedMessage,
        senderPublicKey,
      );
      
      expect(decryptedMessage, equals(plaintextMessage));
    });

    testWidgets('Key exchange protocol', (WidgetTester tester) async {
      await cryptoService._initializeSodium();
      
      // Generate keys for key exchange
      final identityKeyPair = await cryptoService.generateKeyPair();
      final signedPreKeyPair = await cryptoService.generateKeyPair();
      final oneTimeKeyPair = await cryptoService.generateKeyPair();
      
      final identityKey = cryptoService.getPublicKey(identityKeyPair);
      final signedPreKey = cryptoService.getPublicKey(signedPreKeyPair);
      final oneTimePreKey = cryptoService.getPublicKey(oneTimeKeyPair);
      
      // Perform key exchange
      final keyExchangeResult = await cryptoService.performKeyExchange(
        identityKey,
        signedPreKey,
        oneTimePreKey,
      );
      
      expect(keyExchangeResult.sharedSecret, isNotEmpty);
      expect(keyExchangeResult.sessionId, isNotEmpty);
    });

    testWidgets('Secure storage and recovery', (WidgetTester tester) async {
      final testDeviceId = 'test-device-recovery';
      final testUserId = 'test-user-recovery';
      final testAccessToken = 'test-access-token';
      final testRefreshToken = 'test-refresh-token';
      
      // Store authentication data
      await keyStorageService.storeAuthTokens(
        deviceId: testDeviceId,
        userId: testUserId,
        accessToken: testAccessToken,
        refreshToken: testRefreshToken,
      );
      
      // Verify stored data
      final storedDeviceId = await keyStorageService.getDeviceId();
      final storedUserId = await keyStorageService.getUserId();
      final storedAccessToken = await keyStorageService.getAccessToken();
      final storedRefreshToken = await keyStorageService.getRefreshToken();
      
      expect(storedDeviceId, equals(testDeviceId));
      expect(storedUserId, equals(testUserId));
      expect(storedAccessToken, equals(testAccessToken));
      expect(storedRefreshToken, equals(testRefreshToken));
      
      // Test key backup and recovery
      final backupPassword = 'test-backup-password-123!';
      final backupData = await keyStorageService.backupKeys(testDeviceId, backupPassword);
      expect(backupData, isNotEmpty);
      
      // Clear data and restore from backup
      await keyStorageService.clearAllData();
      expect(await keyStorageService.getDeviceId(), isNull);
      
      await keyStorageService.restoreKeys(backupData, backupPassword);
      final restoredDeviceId = await keyStorageService.getDeviceId();
      expect(restoredDeviceId, equals(testDeviceId));
    });

    testWidgets('Digital signatures', (WidgetTester tester) async {
      await cryptoService._initializeSodium();
      
      final testData = 'Important message to sign';
      final testKeyPair = await cryptoService.generateKeyPair();
      final publicKey = cryptoService.getPublicKey(testKeyPair);
      
      // Sign data
      final signature = cryptoService.sign(testData);
      expect(signature, isNotEmpty);
      
      // Verify signature
      final isValid = cryptoService.verify(testData, signature, publicKey);
      expect(isValid, isTrue);
      
      // Test with tampered data
      final isInvalid = cryptoService.verify('Tampered data', signature, publicKey);
      expect(isInvalid, isFalse);
    });

    testWidgets('Complete messaging workflow', (WidgetTester tester) async {
      await cryptoService._initializeSodium();
      
      // Setup two users
      final aliceKeyPair = await cryptoService.generateKeyPair();
      final bobKeyPair = await cryptoService.generateKeyPair();
      
      final alicePublicKey = cryptoService.getPublicKey(aliceKeyPair);
      final bobPublicKey = cryptoService.getPublicKey(bobKeyPair);
      
      // Alice stores her keys
      await keyStorageService.storeIdentityKeyPair('alice-device', aliceKeyPair);
      await keyStorageService.storeAuthTokens(
        deviceId: 'alice-device',
        userId: 'alice-user',
        accessToken: 'alice-token',
        refreshToken: 'alice-refresh',
      );
      
      // Bob stores his keys
      await keyStorageService.storeIdentityKeyPair('bob-device', bobKeyPair);
      await keyStorageService.storeAuthTokens(
        deviceId: 'bob-device',
        userId: 'bob-user',
        accessToken: 'bob-token',
        refreshToken: 'bob-refresh',
      );
      
      // Alice sends message to Bob
      final messageFromAlice = 'Hi Bob, this is a secret message!';
      final encryptedForBob = await cryptoService.encryptMessage(
        messageFromAlice,
        bobPublicKey,
      );
      
      // Bob receives and decrypts message
      final decryptedByBob = await cryptoService.decryptMessage(
        encryptedForBob,
        alicePublicKey,
      );
      
      expect(decryptedByBob, equals(messageFromAlice));
      
      // Bob replies to Alice
      final messageFromBob = 'Hi Alice! Got your message securely!';
      final encryptedForAlice = await cryptoService.encryptMessage(
        messageFromBob,
        alicePublicKey,
      );
      
      // Alice receives and decrypts reply
      final decryptedByAlice = await cryptoService.decryptMessage(
        encryptedForAlice,
        bobPublicKey,
      );
      
      expect(decryptedByAlice, equals(messageFromBob));
    });

    testWidgets('Security validation tests', (WidgetTester tester) async {
      await cryptoService._initializeSodium();
      
      // Test that different messages produce different ciphertexts
      final recipientKeyPair = await cryptoService.generateKeyPair();
      final recipientPublicKey = cryptoService.getPublicKey(recipientKeyPair);
      
      final message1 = 'Message 1';
      final message2 = 'Message 2';
      
      final encrypted1 = await cryptoService.encryptMessage(message1, recipientPublicKey);
      final encrypted2 = await cryptoService.encryptMessage(message2, recipientPublicKey);
      
      expect(encrypted1.ciphertext, isNot(equals(encrypted2.ciphertext)));
      
      // Test that same message produces different ciphertexts (due to random nonce)
      final encrypted1b = await cryptoService.encryptMessage(message1, recipientPublicKey);
      expect(encrypted1.ciphertext, isNot(equals(encrypted1b.ciphertext)));
      
      // Test key generation uniqueness
      final keyPair1 = await cryptoService.generateKeyPair();
      final keyPair2 = await cryptoService.generateKeyPair();
      
      expect(keyPair1.publicKey.asBytes, isNot(equals(keyPair2.publicKey.asBytes)));
      expect(keyPair1.secretKey.asBytes, isNot(equals(keyPair2.secretKey.asBytes)));
    });
  });
}

// Mock widgets for testing
class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Authentication Screen'),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Home Screen'),
      ),
    );
  }
}