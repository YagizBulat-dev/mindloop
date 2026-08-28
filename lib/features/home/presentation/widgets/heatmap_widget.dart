import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A 7×5 heatmap grid showing daily activity for the last 30 days.
///
/// [days] is a list of 30 integers representing card counts (index 0 = 29 days
/// ago, index 29 = today). [startDate] is the date of the first cell (index 0).
///
/// Grid layout follows Pazar (Sunday) → Cumartesi (Saturday) weekly order,
/// reading left-to-right, top-to-bottom.
class HeatmapWidget extends StatelessWidget {
  const HeatmapWidget({
    super.key,
    required this.days,
    required this.startDate,
  });

  final List<int> days;
  final DateTime startDate;

  @override
  Widget build(BuildContext context) {
    assert(days.length == 30, 'days must have exactly 30 elements');

    final startDateOnly = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );

    // Calculate the padding: startDate might not fall on a Sunday.
    // weekday: Mon=1, Tue=2, ..., Sun=7 → we want Sun=0, Mon=1, ..., Sat=6
    final startWeekday = startDateOnly.weekday % 7; // Sun=0
    final totalCells = startWeekday + days.length;
    final rowCount = (totalCells / 7).ceil();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Day-of-week labels (P, S, Ç, P, C, C, C)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: List.generate(7, (col) {
              const labels = ['P', 'S', 'Ç', 'P', 'C', 'C', 'C'];
              return Expanded(
                child: Center(
                  child: Text(
                    labels[col],
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        // Grid
        SizedBox(
          height: rowCount * 22.0,
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemCount: rowCount * 7,
            itemBuilder: (context, index) {
              final cellIndex = index - startWeekday;

              if (cellIndex < 0 || cellIndex >= days.length) {
                // Empty cell outside the 30-day range
                return const SizedBox.shrink();
              }

              final count = days[cellIndex];
              final date = startDateOnly.add(Duration(days: cellIndex));
              final formatted = DateFormat('d MMM').format(date);
              final tooltipText = '$formatted — $count kart';

              return Tooltip(
                message: tooltipText,
                child: Container(
                  decoration: BoxDecoration(
                    color: _cellColor(count),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Color scale: grey (0) → light blue (1-4) → medium blue (5-9) → dark blue (10+).
  Color _cellColor(int count) {
    if (count == 0) {
      return Colors.grey.withOpacity(0.15);
    }
    if (count <= 4) {
      return Colors.blue.withOpacity(0.3);
    }
    if (count <= 9) {
      return Colors.blue.withOpacity(0.6);
    }
    return Colors.blue.withOpacity(0.9);
  }
}
