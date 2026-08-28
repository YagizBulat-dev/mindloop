import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../goals/controllers/daily_goal_controller.dart';
import '../../../review/controllers/review_controller.dart';
import '../../../review/logic/quick_review.dart';
import '../../controllers/deck_controller.dart';
import '../../data/models/deck.dart';
import '../widgets/empty_state.dart';
import '../widgets/rescue_session_card.dart';
import '../widgets/today_summary_card.dart';

class DecksScreen extends GetView<DeckController> {
  const DecksScreen({super.key});

  static const _icons = [
    Icons.menu_book_rounded,
    Icons.language_rounded,
    Icons.science_rounded,
    Icons.psychology_rounded,
  ];
  static const _colors = [0xFFB85C3B, 0xFF71816D, 0xFFB28B46, 0xFF6D748D];

  ReviewController get _reviewController => Get.find<ReviewController>();
  DailyGoalController get _goalController => Get.find<DailyGoalController>();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Desteler')),
    body: SafeArea(
      child: Obx(() {
        if (controller.decks.isEmpty) {
          return EmptyState(
            icon: Icons.auto_stories_outlined,
            title: 'İlk desteni oluştur',
            message:
                'Öğrenmek istediğin konuları desteler halinde düzenle ve her gün kısa tekrarlar yap.',
            action: FilledButton.icon(
              onPressed: () => _showDeckDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Deste oluştur'),
            ),
          );
        }

        final filteredDecks = controller.filteredDecks;
        final summary = _reviewController.todaySummary();
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: Column(
                      children: [
                        TodaySummaryCard(
                          summary: summary,
                          completed: _goalController.completedToday(),
                          goal: _goalController.goalValue,
                          onStartReview: () =>
                              _startToday(context, summary.total),
                          onQuickReview: (minutes) =>
                              _startTimeSession(context, minutes),
                        ),
                        if (summary.seriousBacklog) ...[
                          const SizedBox(height: 12),
                          RescueSessionCard(
                            onStart: () =>
                                _startQuickReview(context, rescueSessionSize),
                          ),
                        ],
                        const SizedBox(height: 16),
                        TextField(
                          key: const ValueKey('deck-search'),
                          onChanged: controller.setSearchQuery,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            labelText: 'Destelerde ara',
                            hintText: 'Deste adı yazın',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: controller.searchQuery.value.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Aramayı temizle',
                                    onPressed: controller.clearSearch,
                                    icon: const Icon(Icons.close),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (filteredDecks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Deste bulunamadı',
                  message:
                      '“${controller.searchQuery.value.trim()}” aramasıyla eşleşen bir deste yok.',
                  action: TextButton.icon(
                    onPressed: controller.clearSearch,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Aramayı temizle'),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.crossAxisExtent >= 900
                        ? 3
                        : constraints.crossAxisExtent >= 560
                        ? 2
                        : 1;
                    return SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisExtent: 150,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final deck = filteredDecks[index];
                        final count = controller.cardsForDeck(deck.id).length;
                        return Semantics(
                          button: true,
                          label: '${deck.name}, $count kart',
                          child: Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => Get.toNamed(
                                AppConstants.deckDetailRoute,
                                arguments: deck.id,
                                preventDuplicates: true,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 58,
                                      height: 58,
                                      decoration: BoxDecoration(
                                        color: Color(
                                          deck.color,
                                        ).withValues(alpha: .15),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Icon(
                                        _iconFor(deck.icon),
                                        color: Color(deck.color),
                                        size: 30,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            deck.name,
                                            style: Theme.of(
                                              context,
                                            ).textTheme.titleLarge,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 8),
                                          Text('$count kart'),
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      tooltip: 'Deste seçenekleri',
                                      onSelected: (value) {
                                        if (value == 'edit') {
                                          _showDeckDialog(
                                            context,
                                            deckId: deck.id,
                                          );
                                        } else if (value == 'delete') {
                                          _confirmDelete(
                                            context,
                                            deck.id,
                                            deck.name,
                                          );
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Yeniden adlandır'),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Sil'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }, childCount: filteredDecks.length),
                    );
                  },
                ),
              ),
          ],
        );
      }),
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _showDeckDialog(context),
      icon: const Icon(Icons.add),
      label: const Text('Yeni deste'),
    ),
  );

  void _startToday(BuildContext context, int dueCount) {
    if (dueCount > 0) {
      Get.toNamed(AppConstants.reviewRoute, preventDuplicates: true);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bugün tekrar bekleyen kart yok.')),
    );
  }

  /// Starts a card-count-bounded Quick Review / rescue session.
  void _startQuickReview(BuildContext context, int limit) {
    if (limit <= 0) return;
    Get.toNamed(
      AppConstants.reviewRoute,
      arguments: {'quick': true, 'limit': limit, 'rescue': true},
      preventDuplicates: true,
    );
  }

  /// Starts a time-based Learning Autopilot session (5/10/15 minutes).
  void _startTimeSession(BuildContext context, int minutes) {
    if (minutes <= 0) return;
    Get.toNamed(
      AppConstants.reviewRoute,
      arguments: {'quick': true, 'minutes': minutes},
      preventDuplicates: true,
    );
  }

  Future<void> _showDeckDialog(BuildContext context, {String? deckId}) async {
    final deck = deckId == null ? null : controller.deckById(deckId);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _DeckDialog(deck: deck),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            deck == null ? 'Deste oluşturuldu.' : 'Deste güncellendi.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    String id,
    String name,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Deste silinsin mi?'),
        content: Text(
          '“$name” ve içindeki tüm kartlar kalıcı olarak silinecek.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await controller.deleteDeck(id);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Deste silindi.')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Deste silinemedi.')));
      }
    }
  }

  IconData _iconFor(int codePoint) => _icons.firstWhere(
    (icon) => icon.codePoint == codePoint,
    orElse: () => Icons.menu_book_rounded,
  );
}

/// Dialog for creating/editing a deck.
///
/// The [TextEditingController] (and [GlobalKey]) are owned by this
/// [StatefulWidget] state, so they are disposed only when the dialog is
/// actually removed from the tree (after `Get.back` completes) — NOT
/// immediately after [showDialog] returns.
///
/// This matters because saving a deck calls [DeckController.addDeck]/
/// [DeckController.updateDeck], which changes the `decks` list and rebuilds
/// the screen behind the dialog. That rebuild makes the [Navigator] rebuild
/// and re-invoke this dialog's `builder` with the same element. If the
/// controller had already been disposed (as it was when disposed right after
/// [showDialog] returned), the rebuild would touch a disposed controller and
/// cascade into deactivating the [GetMaterialApp] subtree, throwing
/// `InheritedElement.debugDeactivated: '_dependents.isEmpty'`
/// (framework.dart:6268).
class _DeckDialog extends StatefulWidget {
  const _DeckDialog({this.deck});

  final Deck? deck;

  @override
  State<_DeckDialog> createState() => _DeckDialogState();
}

class _DeckDialogState extends State<_DeckDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.deck?.name,
  );
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.deck?.description);
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DeckController>();
    return AlertDialog(
      title: Text(widget.deck == null ? 'Yeni deste' : 'Desteyi düzenle'),
      content: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _name,
              autofocus: true,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Deste adı',
                hintText: 'Örn. İspanyolca',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Bir deste adı girin.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Açıklama',
                hintText: 'İsteğe bağlı açıklama',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            try {
              if (widget.deck == null) {
                final index = controller.decks.length;
                await controller.createDeck(
                  name: _name.text,
                  description: _descriptionController.text,
                  icon: DecksScreen
                      ._icons[index % DecksScreen._icons.length]
                      .codePoint,
                  color:
                      DecksScreen._colors[index % DecksScreen._colors.length],
                );
              } else {
                await controller.updateDeck(widget.deck!, name: _name.text);
              }
              Get.back(result: true);
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Deste kaydedilemedi.')),
                );
              }
            }
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
