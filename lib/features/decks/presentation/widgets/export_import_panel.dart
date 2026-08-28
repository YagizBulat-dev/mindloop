import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../goals/data/models/daily_goal.dart';
import '../../../goals/data/models/learning_goal.dart';
import '../../../review/data/models/learning_session.dart';
import '../../data/models/app_card.dart';
import '../../data/models/card_review_state.dart';
import '../../data/models/deck.dart';
import '../../service/export_service.dart';

/// Panel with "Export" and "Import" buttons for backing up / restoring user
/// data. No GetX dependency — this widget works standalone.
class ExportImportPanel extends StatefulWidget {
  const ExportImportPanel({super.key});

  @override
  State<ExportImportPanel> createState() => _ExportImportPanelState();
}

class _ExportImportPanelState extends State<ExportImportPanel> {
  bool _busy = false;

  ExportService _service() => ExportService(
        deckBox: Hive.box<Deck>(AppConstants.decksBox),
        cardBox: Hive.box<AppCard>(AppConstants.cardsBox),
        reviewBox: Hive.box<CardReviewState>(AppConstants.reviewStatesBox),
        reviewLogBox: Hive.box<int>(AppConstants.reviewLogBox),
        dailyGoalBox: Hive.box<int>(AppConstants.dailyGoalBox),
        dailyGoalSettingsBox:
            Hive.box<DailyGoal>(AppConstants.dailyGoalSettingsBox),
        learningGoalBox:
            Hive.box<LearningGoal>(AppConstants.learningGoalBox),
        learningSessionBox:
            Hive.box<LearningSession>(AppConstants.learningSessionBox),
        reviewQualityLogBox:
            Hive.box<int>(AppConstants.reviewQualityLogBox),
      );

  // -- Export ----------------------------------------------------------------

  Future<void> _exportData() async {
    setState(() => _busy = true);
    try {
      final json = await _service().exportAllToJson();
      final dir = await getApplicationDocumentsDirectory();
      final file = File(
        '${dir.path}/mindloop_backup_${DateTime.now().millisecondsSinceEpoch}.json',
      );
      await file.writeAsString(json);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Veriler kaydedildi: ${file.path}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Dışa aktarma başarısız: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // -- Import ----------------------------------------------------------------

  Future<void> _importData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('İçe aktar'),
        content: const Text(
          'Mevcut tüm veriler, yedekleme dosyasındaki verilerle '
          'değiştirilecek. Bu işlem geri alınamaz. Devam edilsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Evet, aktar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      // In a real app, file_picker would open here. For the panel, we
      // read the most recent backup from the documents directory.
      final dir = await getApplicationDocumentsDirectory();
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort(
          (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
        );

      if (files.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Yedekleme dosyası bulunamadı.')),
          );
        }
        return;
      }

      final json = await files.first.readAsString();
      await _service().importFromJson(json);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Veriler başarıyla aktarıldı.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('İçe aktarma başarısız: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Yedekleme',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            const Text(
              'Tüm verilerini dışa aktar veya daha önce kaydettiğin '
              'bir yedeklemeyi içe aktar.',
            ),
            const SizedBox(height: 16),
            if (_busy)
              const Center(child: CircularProgressIndicator())
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _exportData,
                      icon: const Icon(Icons.upload_file_outlined),
                      label: const Text('Verileri dışa aktar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _importData,
                      icon: const Icon(Icons.download_outlined),
                      label: const Text('İçe aktar'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
