import 'package:flutter/material.dart';

import '../logic/card_quality.dart';

/// Calm, soft quality feedback shown under the card form. Renders nothing when
/// the result is clean; blocking issues (only required-empty today) are drawn
/// with the error color, warnings with a warm, quiet tint. Never blocks saving.
class CardQualityPanel extends StatelessWidget {
  const CardQualityPanel({super.key, required this.result});

  final CardQualityResult result;

  @override
  Widget build(BuildContext context) {
    if (result.isClean) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final blocking = result.overallSeverity == CardQualitySeverity.block;
    final color = blocking
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    return Card(
      margin: EdgeInsets.zero,
      color: color.withValues(alpha: .07),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              blocking ? Icons.error_outline : Icons.lightbulb_outline,
              color: color,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final issue in result.issues)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        issue.message,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
