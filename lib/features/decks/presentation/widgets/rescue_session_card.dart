import 'package:flutter/material.dart';

/// Non-judgmental rescue session offer shown when the due backlog is large.
/// It never pushes the whole backlog plan; the session uses the same 10-card
/// prioritized selection and the normal SM-2 review flow.
class RescueSessionCard extends StatelessWidget {
  const RescueSessionCard({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Kurtarma seansı', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            const Text(
              'Biraz kart birikmiş; sorun değil. Tüm listeyi tamamlamak '
              'zorunda değilsin — en öncelikli 10 kartla küçük bir adım atalım.',
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: onStart,
                icon: const Icon(Icons.healing_rounded),
                label: const Text('10 kartla başla'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
