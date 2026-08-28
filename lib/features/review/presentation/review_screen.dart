import 'dart:io';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart' show startOfDay;
import '../../decks/controllers/deck_controller.dart';
import '../../decks/data/models/app_card.dart';
import '../../decks/logic/spaced_repetition.dart';
import '../../decks/presentation/widgets/empty_state.dart';
import '../../goals/controllers/learning_goal_controller.dart';
import '../../notifications/controllers/notification_settings_controller.dart';
import '../../notifications/logic/notification_content.dart';
import '../controllers/learning_session_controller.dart';
import '../controllers/review_controller.dart';
import '../data/models/learning_session.dart';
import '../logic/cloze_parser.dart';
import '../logic/session_summary.dart';
import '../logic/session_tracker.dart';
import 'widgets/completion_view.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  late final ReviewController controller;
  late final LearningSessionController _sessionController;
  late final ReviewSessionArgs? _sessionArgs;
  late final bool _hasValidArguments;
  bool _exitDialogOpen = false;
  bool _finished = false;
  bool _reminderRefreshed = false;

  // Cloze-specific: whether the user has revealed the gap answers.
  bool _clozeRevealed = false;

  @override
  void initState() {
    super.initState();
    controller = Get.find<ReviewController>();
    _sessionController = Get.find<LearningSessionController>();
    _sessionArgs = ReviewSessionArgs.from(Get.arguments);
    _hasValidArguments = _sessionArgs != null;
    if (_sessionArgs != null) {
      final args = _sessionArgs;
      if (args.quick && args.minutes != null) {
        controller.loadAutopilotSession(minutes: args.minutes!);
      } else if (args.quick) {
        controller.loadQuickReview(limit: args.limit);
      } else if (args.examGoalId != null) {
        final goal = Get.find<LearningGoalController>().goalById(
          args.examGoalId!,
        );
        if (goal != null) {
          controller.loadDueCardsForGoal(goal.deckIds);
        }
      } else {
        controller.loadDueCards(deckId: args.deckId);
      }
      _startSessionTracking(args);
    }
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  /// Starts session tracking only when there is actually something to study;
  /// empty loads show a calm message instead of a fake completed session.
  void _startSessionTracking(ReviewSessionArgs args) {
    if (controller.dueCards.isEmpty) return;
    _sessionController.startSession(
      mode: args.sessionMode,
      plannedCount: controller.dueCards.length,
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _requestExit();
    },
    child: Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Tekrardan çık',
          onPressed: _requestExit,
          icon: const Icon(Icons.close),
        ),
        title: Text(_appBarTitle),
        actions: [
          Obx(
            () => IconButton(
              tooltip: controller.canUndo.value
                  ? 'Son kararı geri al (yalnızca bu oturumda)'
                  : 'Geri alınabilecek karar yok',
              onPressed:
                  controller.canUndo.value && !controller.isSubmitting.value
                  ? _undo
                  : null,
              icon: const Icon(Icons.undo_rounded),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: !_hasValidArguments
            ? EmptyState(
                icon: Icons.error_outline,
                title: 'Tekrar açılamadı',
                message:
                    'Geçersiz deste bilgisi nedeniyle tekrar başlatılamadı.',
                action: FilledButton.icon(
                  onPressed: Get.back,
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Geri dön'),
                ),
              )
            : Obx(() {
                final card = controller.currentCard;
                if (card == null) {
                  if (_sessionController.current != null) {
                    return _completionView();
                  }
                  return EmptyState(
                    icon: Icons.task_alt_rounded,
                    title: 'Bugünlük tamam!',
                    message:
                        'Zamanı gelen tüm kartları tekrar ettiniz. Yarın yeniden görüşürüz.',
                  );
                }
                final deckName =
                    Get.find<DeckController>().deckById(card.deckId)?.name ??
                    'Bilinmeyen deste';
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Column(
                        children: [
                          // --- Progress bar ---
                          Row(
                            children: [
                              Expanded(
                                child: LinearProgressIndicator(
                                  value:
                                      controller.currentIndex.value /
                                      controller.dueCards.length,
                                  minHeight: 8,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Text('${controller.remaining} kaldı'),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  deckName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                '${controller.displayPosition} / ${controller.totalCards}',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // --- Card area ---
                          Expanded(
                            child: _buildCardContent(card),
                          ),
                          const SizedBox(height: 20),

                          // --- Quality / reveal buttons ---
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            child: controller.answerVisible.value
                                ? Wrap(
                                    key: const ValueKey('quality'),
                                    spacing: 8,
                                    runSpacing: 8,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      _qualityButton(
                                        'Tekrar',
                                        ReviewQuality.again,
                                        Colors.red.shade700,
                                      ),
                                      _qualityButton(
                                        'Zor',
                                        ReviewQuality.hard,
                                        Colors.orange.shade800,
                                      ),
                                      _qualityButton(
                                        'İyi',
                                        ReviewQuality.good,
                                        AppTheme.sage,
                                      ),
                                      _qualityButton(
                                        'Kolay',
                                        ReviewQuality.easy,
                                        Colors.blue.shade700,
                                      ),
                                      // --- Extra tools row ---
                                      _toolButton(
                                        key: 'difficulty',
                                        icon: Icons.tune_rounded,
                                        tooltip: 'Zorluk ayarı',
                                        onPressed: _openDifficultySheet,
                                      ),
                                      _toolButton(
                                        key: 'snooze',
                                        icon: Icons.snooze_rounded,
                                        tooltip: 'Ertele',
                                        onPressed: _openSnoozeSheet,
                                      ),
                                    ],
                                  )
                                : FilledButton.icon(
                                    key: const ValueKey('reveal'),
                                    onPressed: _reveal,
                                    icon: const Icon(Icons.visibility_outlined),
                                    label: const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 13,
                                      ),
                                      child: Text('Cevabı göster'),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
      ),
    ),
  );

  // ---------------------------------------------------------------------------
  // Card content – dispatches by card type
  // ---------------------------------------------------------------------------

  Widget _buildCardContent(AppCard card) {
    return switch (card.effectiveCardType) {
      CardType.basic => _buildFlipCard(card),
      CardType.reverse => _buildFlipCard(card, isReverse: true),
      CardType.cloze => _buildClozeCard(card),
    };
  }

  // ---------------------------------------------------------------------------
  // Flip card (basic & reverse)
  // ---------------------------------------------------------------------------

  Widget _buildFlipCard(AppCard card, {bool isReverse = false}) {
    return Semantics(
      button: !controller.answerVisible.value,
      label: controller.answerVisible.value
          ? 'Cevap: ${card.back}'
          : 'Soru: ${card.front}. Cevabı görmek için dokunun.',
      child: GestureDetector(
        onTap: controller.answerVisible.value ? null : _reveal,
        child: AnimatedBuilder(
          animation: _flipController,
          builder: (context, _) {
            final angle = _flipController.value * math.pi;
            final showBack = angle >= math.pi / 2;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .001)
                ..rotateY(angle),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..rotateY(showBack ? math.pi : 0),
                child: Card(
                  child: SizedBox.expand(
                    child: LayoutBuilder(
                      builder: (context, constraints) => Padding(
                        padding: EdgeInsets.all(
                          constraints.maxHeight < 320 ? 16 : 32,
                        ),
                        child: Column(
                          children: [
                            Text(
                              showBack ? 'CEVAP' : 'SORU',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                    color: AppTheme.terracotta,
                                    letterSpacing: 2,
                                  ),
                            ),
                            const SizedBox(height: 12),
                            // Media on the front
                            if (!showBack) ...[
                              _MediaWidget(path: card.imagePath),
                              _AudioWidget(path: card.audioPath),
                            ],
                            Expanded(
                              child: SingleChildScrollView(
                                child: Text(
                                  showBack ? card.back : card.front,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium,
                                ),
                              ),
                            ),
                            if (!showBack) ...[
                              const SizedBox(height: 12),
                              const Text('Cevabı görmek için dokun'),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Cloze card
  // ---------------------------------------------------------------------------

  Widget _buildClozeCard(AppCard card) {
    final clozeResult = parseCloze(card.front);
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: controller.answerVisible.value ? null : _reveal,
      child: Card(
        child: SizedBox.expand(
          child: LayoutBuilder(
            builder: (context, constraints) => Padding(
              padding: EdgeInsets.all(constraints.maxHeight < 320 ? 16 : 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    controller.answerVisible.value ? 'CEVAP' : 'SORU',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppTheme.terracotta,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Media
                  _MediaWidget(path: card.imagePath),
                  _AudioWidget(path: card.audioPath),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Text(
                        controller.answerVisible.value
                            ? card.back
                            : clozeResult.rendered,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                    ),
                  ),
                  if (!controller.answerVisible.value) ...[
                    const SizedBox(height: 12),
                    const Text('Cevabı görmek için dokun'),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  String get _appBarTitle {
    final args = _sessionArgs;
    if (args == null) return 'Tekrar';
    return switch (args.sessionMode) {
      SessionMode.autopilot => 'Akıllı seans',
      SessionMode.quick => 'Hızlı tekrar',
      SessionMode.rescue => 'Kurtarma seansı',
      SessionMode.exam => 'Sınav tekrarı',
      SessionMode.normal => 'Günlük tekrar',
    };
  }

  Widget _completionView() {
    _refreshDailyReminder();
    final current = _sessionController.current;
    final now = DateTime.now();
    final nextStudy = estimateNextStudy(controller.allReviewStates, now);
    final summary = buildCompletionSummary(
      plannedCount: current?.plannedCount ?? controller.totalCards,
      qualityCounts: current?.qualityCounts ?? const [],
      nextStudyEstimate: nextStudy,
      now: now,
    );
    return CompletionView(
      summary: summary,
      onFinish: () => _finishAndLeave(),
      onStats: () => _finishAndGoToStats(),
      onUndo: controller.canUndo.value ? _undo : null,
    );
  }

  Widget _qualityButton(String label, ReviewQuality quality, Color color) =>
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          minimumSize: const Size(100, 48),
        ),
        onPressed: controller.isSubmitting.value
            ? null
            : () async {
                await controller.submitReview(quality);
                if (mounted) {
                  _flipController.value = 0;
                  _clozeRevealed = false;
                }
              },
        child: Text(label),
      );

  // ---------------------------------------------------------------------------
  // Tool buttons (difficulty override + snooze)
  // ---------------------------------------------------------------------------

  Widget _toolButton({
    required String key,
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return IconButton.filledTonal(
      key: ValueKey(key),
      tooltip: tooltip,
      onPressed: controller.isSubmitting.value ? null : onPressed,
      icon: Icon(icon, size: 22),
    );
  }

  // ---------------------------------------------------------------------------
  // Difficulty override bottom sheet
  // ---------------------------------------------------------------------------

  void _openDifficultySheet() {
    final card = controller.currentCard;
    if (card == null) return;
    final state = controller.reviewStateFor(card.id);
    var easeValue = state?.easeFactor ?? 2.5;

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final description = easeValue <= 1.6
                ? 'Çok zor — kısa aralıklarla tekrar edecek'
                : easeValue <= 2.0
                    ? 'Zor — SM-2 aralığını kısaltır'
                    : easeValue <= 2.5
                        ? 'Normal (varsayılan)'
                        : easeValue <= 2.8
                            ? 'Kolay — aralıklar uzayacak'
                            : 'Çok kolay — en uzun aralık';
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant
                          .withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Zorluk Ayarı',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ease Factor: ${easeValue.toStringAsFixed(2)}',
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Slider(
                    value: easeValue,
                    min: 1.3,
                    max: 3.0,
                    divisions: 170,
                    label: easeValue.toStringAsFixed(2),
                    onChanged: (v) => setSheetState(() => easeValue = v),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '1.3 (Zor)',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                      Text(
                        '3.0 (Kolay)',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        await controller.submitReviewWithOverride(
                          ReviewQuality.good,
                          easeValue,
                        );
                        if (mounted) {
                          _flipController.value = 0;
                          _clozeRevealed = false;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              duration: const Duration(seconds: 2),
                              content: Text(
                                'Zorluk ayarı uygulandı '
                                '(EF: ${easeValue.toStringAsFixed(2)})',
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text('Uygula ve İlerle'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Snooze bottom sheet
  // ---------------------------------------------------------------------------

  void _openSnoozeSheet() {
    final card = controller.currentCard;
    if (card == null) return;

    final options = <_SnoozeOption>[
      _SnoozeOption(label: '1 Gün', duration: const Duration(days: 1)),
      _SnoozeOption(label: '3 Gün', duration: const Duration(days: 3)),
      _SnoozeOption(label: '7 Gün', duration: const Duration(days: 7)),
      _SnoozeOption(label: 'Özel tarih', duration: null),
    ];

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant
                      .withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Kartı Ertele',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Bu kart belirtilen süre kadar tekrar listesinden çıkarılacak.',
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ...options.map(
                (opt) => ListTile(
                  title: Text(opt.label),
                  leading: Icon(
                    opt.duration != null
                        ? Icons.schedule_rounded
                        : Icons.calendar_today_rounded,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    if (opt.duration != null) {
                      await _applySnooze(opt.duration!);
                    } else {
                      await _pickCustomSnoozeDate();
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _applySnooze(Duration duration) async {
    await controller.snoozeCurrentCard(duration);
    if (!mounted) return;
    _flipController.value = 0;
    _clozeRevealed = false;
    final label = _durationLabel(duration);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text('Kart $label ertelendi.'),
      ),
    );
  }

  Future<void> _pickCustomSnoozeDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now.add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Erteleme tarihi seçin',
      cancelText: 'İptal',
      confirmText: 'Ertele',
    );
    if (picked == null || !mounted) return;
    final duration = picked.difference(startOfDay(now));
    await _applySnooze(duration);
  }

  String _durationLabel(Duration d) {
    final days = d.inDays;
    if (days == 1) return '1 gün';
    if (days > 1) return '$days gün';
    final hours = d.inHours;
    if (hours > 0) return '$hours saat';
    return '${d.inMinutes} dakika';
  }

  void _reveal() {
    if (controller.isSubmitting.value) return;
    controller.revealAnswer();
    final card = controller.currentCard;
    if (card?.effectiveCardType == CardType.reverse) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text(
            'Reverse card — soru ve cevap iki yönlü soruldu.',
          ),
        ),
      );
    }
    if (card?.effectiveCardType == CardType.cloze) {
      setState(() => _clozeRevealed = true);
    }
    _flipController.forward();
  }

  Future<void> _undo() async {
    final undone = await controller.undoLastReview();
    if (!mounted) return;
    if (undone) {
      _flipController.value = 1;
      _clozeRevealed = false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Son karar geri alındı. Bu kartı yeniden değerlendirebilirsin.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Karar geri alınamadı. Geri alma yalnızca bu oturumdaki son karar için kullanılabilir.',
          ),
        ),
      );
    }
  }

  Future<void> _requestExit() async {
    if (_exitDialogOpen || _finished) return;
    _exitDialogOpen = true;
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          controller.currentCard == null
              ? 'Oturumu tamamla'
              : 'Tekrardan çıkılsın mı?',
        ),
        content: Text(
          controller.currentCard == null
              ? 'Bu oturumu tamamlanmış olarak kaydet ve ana sayfaya dön.'
              : 'Bu oturum erken bitti olarak kaydedilir ve tamamlanmış sayılmaz. '
                    'Bugüne kadar yaptığın tekrarlar kayıtlı kalır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(controller.currentCard == null ? 'Tamamla' : 'Çık'),
          ),
        ],
      ),
    );
    _exitDialogOpen = false;
    if (shouldExit == true && mounted) {
      await _finishAndLeave(earlyExit: controller.currentCard != null);
    }
  }

  /// Persists the session (early exits are marked, not faked as completed)
  /// and pops back to the root (home shell).
  Future<void> _finishAndLeave({bool earlyExit = false}) async {
    if (_finished) return;
    _finished = true;
    try {
      await _sessionController.finishSession(earlyExit: earlyExit);
    } catch (_) {
      // Nothing persisted (e.g. no active session); leaving is still safe.
    }
    if (!mounted) return;
    Get.until((route) => route.isFirst);
  }

  Future<void> _finishAndGoToStats() async {
    await _finishAndLeave();
    if (!mounted) return;
    Get.toNamed(AppConstants.statsRoute, preventDuplicates: true);
  }

  /// Re-syncs the optional daily reminder with today's remaining workload once
  /// the session completes. Notifications are opt-in and never fatal here.
  void _refreshDailyReminder() {
    if (_reminderRefreshed) return;
    _reminderRefreshed = true;
    try {
      final notification = Get.find<NotificationSettingsController>();
      final summary = controller.todaySummary();
      notification.refreshReminder(
        dueCount: summary.total,
        estimatedMinutes: estimateReminderMinutes(summary.total),
      );
    } catch (_) {
      // Reminder refresh is best-effort; the completion view must keep working.
    }
  }
}

// ---------------------------------------------------------------------------
// Media widgets
// ---------------------------------------------------------------------------

/// Displays an image from a file path or asset path, or nothing if [path] is null.
class _MediaWidget extends StatelessWidget {
  const _MediaWidget({this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    if (path == null || path!.isEmpty) return const SizedBox.shrink();
    final isAsset = path!.startsWith('assets/');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: isAsset
            ? Image.asset(
                path!,
                height: 120,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              )
            : Image.file(
                File(path!),
                height: 120,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
      ),
    );
  }
}

/// Simple play / pause button for an audio file. Disposes the [AudioPlayer]
/// when removed from the tree.
class _AudioWidget extends StatefulWidget {
  const _AudioWidget({this.path});

  final String? path;

  @override
  State<_AudioWidget> createState() => _AudioWidgetState();
}

class _AudioWidgetState extends State<_AudioWidget> {
  AudioPlayer? _player;
  bool _playing = false;

  @override
  void didUpdateWidget(covariant _AudioWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) {
      _stopAndDispose();
    }
  }

  @override
  void dispose() {
    _stopAndDispose();
    super.dispose();
  }

  void _stopAndDispose() {
    _player?.stop();
    _player?.dispose();
    _player = null;
    _playing = false;
  }

  Future<void> _toggle() async {
    if (widget.path == null || widget.path!.isEmpty) return;
    _player ??= AudioPlayer();

    if (_playing) {
      await _player!.pause();
      if (mounted) setState(() => _playing = false);
    } else {
      final isAsset = widget.path!.startsWith('assets/');
      if (isAsset) {
        await _player!.play(AssetSource(widget.path!.replaceFirst('assets/', '')));
      } else {
        await _player!.play(DeviceFileSource(widget.path!));
      }
      _player!.onPlayerComplete.listen((_) {
        if (mounted) setState(() => _playing = false);
      });
      if (mounted) setState(() => _playing = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.path == null || widget.path!.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Center(
        child: IconButton.filledTonal(
          onPressed: _toggle,
          icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
          tooltip: _playing ? 'Duraklat' : 'Oynat',
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Snooze option helper
// ---------------------------------------------------------------------------

class _SnoozeOption {
  const _SnoozeOption({required this.label, this.duration});
  final String label;
  final Duration? duration;
}
