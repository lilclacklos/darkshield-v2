import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SeedPhraseDisplay extends StatelessWidget {
  final List<String> seedPhrase;
  final VoidCallback onCopy;

  const SeedPhraseDisplay({
    super.key,
    required this.seedPhrase,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(8),
            color: Colors.grey.withAlpha(26),
          ),
          child: Column(
            children: [
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                children: List.generate(
                  seedPhrase.length,
                  (index) => _buildWordChip(index),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Copy to Clipboard'),
            onPressed: () {
              Clipboard.setData(
                ClipboardData(text: seedPhrase.join(' ')),
              );
              onCopy();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWordChip(int index) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue.withAlpha(26),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.blue, width: 0.5),
      ),
      child: Center(
        child: Text(
          '${index + 1}. ${seedPhrase[index]}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
