import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/services/crypto_service.dart';
import '../../../../core/services/storage_service.dart';
import '../widgets/seed_phrase_display.dart';
import '../widgets/device_key_creation.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  int _currentStep = 0;
  List<String>? _seedPhrase;
  Map<String, String>? _deviceKeys;

  @override
  void initState() {
    super.initState();
    _initializeOnboarding();
  }

  Future<void> _initializeOnboarding() async {
    final cryptoService = context.read<CryptoService>();
    try {
      final seedPhrase = await cryptoService.generateSeedPhrase();
      setState(() {
        _seedPhrase = seedPhrase;
      });
    } catch (e) {
      _showError('Failed to generate seed phrase: $e');
    }
  }

  Future<void> _proceedToKeyCreation() async {
    if (_seedPhrase == null) return;

    final cryptoService = context.read<CryptoService>();
    try {
      final keys = await cryptoService.generateDeviceKeyPair();
      setState(() {
        _deviceKeys = keys;
        _currentStep = 1;
      });
    } catch (e) {
      _showError('Failed to generate device keys: $e');
    }
  }

  Future<void> _completeOnboarding() async {
    if (_seedPhrase == null || _deviceKeys == null) return;

    final storage = context.read<StorageService>();
    try {
      // Store seed phrase and keys
      await storage.setSeedPhrase(_seedPhrase!.join(' '));
      await storage.setDevicePrivateKey(_deviceKeys!['privateKey']!);
      await storage.setDevicePublicKey(_deviceKeys!['publicKey']!);

      if (mounted) {
        Navigator.of(context).pushReplacementNamed('/chat');
      }
    } catch (e) {
      _showError('Failed to complete onboarding: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DarkShield Onboarding'),
        elevation: 0,
      ),
      body: _currentStep == 0
          ? _buildSeedPhraseStep()
          : _buildDeviceKeyStep(),
    );
  }

  Widget _buildSeedPhraseStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Step 1: Seed Phrase Generation',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const Text(
            'Your seed phrase is a 12-word recovery key. Store it safely in a secure location. '
            'Never share it with anyone.',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 32),
          if (_seedPhrase != null)
            SeedPhraseDisplay(
              seedPhrase: _seedPhrase!,
              onCopy: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Seed phrase copied to clipboard')),
                );
              },
            )
          else
            const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 48),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _seedPhrase != null ? _proceedToKeyCreation : null,
              child: const Text('I have stored my seed phrase safely'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceKeyStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Step 2: Device Key Creation',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const Text(
            'Your device key is automatically generated and stored securely on this device. '
            'It will be used to encrypt and sign your messages.',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 32),
          if (_deviceKeys != null)
            DeviceKeyCreation(
              publicKey: _deviceKeys!['publicKey']!,
              isCreated: true,
            )
          else
            const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 48),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _currentStep = 0;
                    });
                  },
                  child: const Text('Back'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: _completeOnboarding,
                  child: const Text('Complete Setup'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
