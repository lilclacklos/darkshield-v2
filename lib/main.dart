import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app/app.dart';
import 'core/services/crypto_service.dart';
import 'core/services/storage_service.dart';
import 'core/services/network_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize services
  final storageService = StorageService();
  await storageService.init();

  final cryptoService = CryptoService();
  await cryptoService.init();

  final networkService = NetworkService();

  runApp(
    MultiProvider(
      providers: [
        Provider<StorageService>(create: (_) => storageService),
        Provider<CryptoService>(create: (_) => cryptoService),
        Provider<NetworkService>(create: (_) => networkService),
      ],
      child: const DarkShieldApp(),
    ),
  );
}
