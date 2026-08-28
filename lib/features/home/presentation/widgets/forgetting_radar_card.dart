import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../review/logic/forgetting_radar.dart';

/// Forgetting Radar card: a calm, non-judgmental overview of due-card risk.
/// Reviewed due cards are split into Düşük/Orta/Yüksek bands; new cards are
/// listed separately because they carry no schedule risk yet.
class ForgettingRadarCard extends StatelessWidget {
  const ForgettingRadarCard({super.key, required this.radar});

  final ForgettingRadar radar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.radar_rounded, color: AppTheme.terracotta),
                const SizedBox(width: 10),
                Text('Unutma radarı', style: theme.textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 12),
            if (radar.total == 0)
              const Text('Şu an değerlendirilecek kart yok.')
            else ...[
              if (radar.newCount > 0)
                _RadarRow(
                  label: 'Yeni',
                  count: radar.newCount,
                  color: theme.colorScheme.primary,
                ),
              _RadarRow(
                label: 'Düşük risk',
                count: radar.lowCount,
                color: AppTheme.sage,
              ),
              _RadarRow(
                label: 'Orta risk',
                count: radar.mediumCount,
                color: const Color(0xFFB28B46),
              ),
              _RadarRow(
                label: 'Yüksek risk',
                count: radar.highCount,
                color: AppTheme.terracotta,
              ),
              const SizedBox(height: 12),
              Text(
                radar.atRiskTotal == 0
                    ? 'Bugün yüksek riskli kart yok. Ritmin iyi görünüyor.'
                    : radar.atRiskTotal == 1
                    ? '1 kart için unutma riski yükselmiş; istersen onunla başlayabiliriz.'
                    : '${radar.atRiskTotal} kart için unutma riski yükselmiş; '
                          'istersen onlarla başlayabiliriz.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RadarRow extends StatelessWidget {
  const _RadarRow({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label)),
        Text('$count', style: Theme.of(context).textTheme.titleMedium),
      ],
    ),
  );
}
