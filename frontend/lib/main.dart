import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logger/logger.dart';

import 'blocs/auth/auth_bloc.dart';
import 'blocs/messages/messages_bloc.dart';
import 'services/crypto_service.dart';
import 'services/api_service.dart';
import 'services/key_storage_service.dart';
import 'screens/home_screen.dart';
import 'screens/auth_screen.dart';

void main() {
  runApp(const DarkShieldApp());
}

class DarkShieldApp extends StatelessWidget {
  const DarkShieldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DarkShield',
      theme: ThemeData(
        primarySwatch: Colors.grey,
        primaryColor: const Color(0xFF1a1a1a),
        scaffoldBackgroundColor: const Color(0xFF121212),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1a1a1a),
          foregroundColor: Colors.white,
        ),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Colors.white),
          bodyMedium: TextStyle(color: Colors.white),
        ),
      ),
      home: MultiRepositoryProvider(
        providers: [
          RepositoryProvider(
            create: (context) => const FlutterSecureStorage(),
          ),
          RepositoryProvider(
            create: (context) => CryptoService(),
          ),
          RepositoryProvider(
            create: (context) => KeyStorageService(
              secureStorage: context.read<FlutterSecureStorage>(),
              cryptoService: context.read<CryptoService>(),
            ),
          ),
          RepositoryProvider(
            create: (context) => ApiService(
              cryptoService: context.read<CryptoService>(),
              keyStorageService: context.read<KeyStorageService>(),
            ),
          ),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (context) => AuthBloc(
                apiService: context.read<ApiService>(),
                keyStorageService: context.read<KeyStorageService>(),
              ),
            ),
            BlocProvider(
              create: (context) => MessagesBloc(
                apiService: context.read<ApiService>(),
                cryptoService: context.read<CryptoService>(),
              ),
            ),
          ],
          child: const AppNavigator(),
        ),
      ),
    );
  }
}

class AppNavigator extends StatelessWidget {
  const AppNavigator({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is Authenticated) {
          return const HomeScreen();
        } else {
          return const AuthScreen();
        }
      },
    );
  }
}