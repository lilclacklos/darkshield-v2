import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../features/auth/presentation/pages/onboarding_page.dart';
import '../features/chat/presentation/pages/chat_page.dart';
import '../core/services/storage_service.dart';

class DarkShieldApp extends StatelessWidget {
  const DarkShieldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DarkShield',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: const AppRouter(),
    );
  }

  ThemeData _buildTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1F1F1F),
        brightness: Brightness.dark,
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
      ),
    );
  }
}

class AppRouter extends StatelessWidget {
  const AppRouter({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isUserLoggedIn(context),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData && snapshot.data == true) {
          return const ChatPage();
        }

        return const OnboardingPage();
      },
    );
  }

  Future<bool> _isUserLoggedIn(BuildContext context) async {
    final storage = context.read<StorageService>();
    final seedPhrase = await storage.getSeedPhrase();
    return seedPhrase != null && seedPhrase.isNotEmpty;
  }
}
