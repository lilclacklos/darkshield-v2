import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DeviceKeyCreation extends StatelessWidget {
  final String publicKey;
  final bool isCreated;

  const DeviceKeyCreation({
    super.key,
    required this.publicKey,
    this.isCreated = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: isCreated ? Colors.green : Colors.orange,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(8),
            color: (isCreated ? Colors.green : Colors.orange).withAlpha(26),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isCreated ? Icons.check_circle : Icons.pending,
                    color: isCreated ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isCreated ? 'Device Key Created' : 'Creating Device Key...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isCreated ? Colors.green : Colors.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (isCreated) ...[
                const Text(
                  'Your device public key:',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(51),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: SelectableText(
                    publicKey,
                    style: const TextStyle(
                      fontSize: 10,
                      fontFamily: 'monospace',
                      wordSpacing: 2,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy Public Key'),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: publicKey));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Public key copied to clipboard'),
                        ),
                      );
                    },
                  ),
                ),
              ] else ...[
                const SizedBox(height: 8),
                const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.withAlpha(26),
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Text(
            '📌 Your device key will be stored securely in your device\'s secure storage '
            '(Android Keystore, iOS Keychain, or platform-specific secure storage). '
            'It cannot be recovered if lost.',
            style: TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }
}
