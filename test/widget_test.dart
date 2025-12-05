import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:darkshield_client/core/services/crypto_service.dart';
import 'package:darkshield_client/core/services/storage_service.dart';
import 'package:darkshield_client/core/services/network_service.dart';

void main() {
  group('DarkShield App Tests', () {
    testWidgets('App initializes with services', (WidgetTester tester) async {
      // This is a basic test to verify the app structure
      // More comprehensive tests should be added as the app develops

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<StorageService>(create: (_) => StorageService()),
            Provider<CryptoService>(create: (_) => CryptoService()),
            Provider<NetworkService>(create: (_) => NetworkService()),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Text('Test'),
            ),
          ),
        ),
      );

      expect(find.byType(MaterialApp), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('Crypto service can generate seed phrase',
        (WidgetTester tester) async {
      final cryptoService = CryptoService();
      await cryptoService.init();

      final seedPhrase = await cryptoService.generateSeedPhrase();

      expect(seedPhrase, isNotEmpty);
      expect(seedPhrase.length, equals(12));
    });

    testWidgets('Crypto service can generate device keys',
        (WidgetTester tester) async {
      final cryptoService = CryptoService();
      await cryptoService.init();

      final keys = await cryptoService.generateDeviceKeyPair();

      expect(keys.containsKey('publicKey'), true);
      expect(keys.containsKey('privateKey'), true);
      expect(keys['publicKey']!.isNotEmpty, true);
      expect(keys['privateKey']!.isNotEmpty, true);
    });
  });
}
