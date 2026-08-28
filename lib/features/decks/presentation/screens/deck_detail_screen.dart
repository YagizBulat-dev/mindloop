import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/normalization.dart';
import '../../../../core/utils/tag_utils.dart';
import '../../../review/controllers/review_controller.dart';
import '../../../review/logic/card_insights.dart';
import '../../controllers/deck_controller.dart';
import '../../data/models/app_card.dart';
import '../widgets/empty_state.dart';

class DeckDetailScreen extends StatefulWidget {
  const DeckDetailScreen({super.key});

  @override
  State<DeckDetailScreen> createState() => _DeckDetailScreenState();
}

class _DeckDetailScreenState extends State<DeckDetailScreen> {
  late final DeckController controller;
  late final ReviewController reviewController;
  late final TextEditingController _search;
  String _query = '';
  String? _tagFilter;

  @override
  void initState() {
    super.initState();
    controller = Get.find<DeckController>();
    reviewController = Get.find<ReviewController>();
    _search = TextEditingController();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final arguments = Get.arguments;
    final deckId = arguments is String && arguments.trim().isNotEmpty
        ? arguments
        : null;
    if (deckId == null) {
      return Scaffold(
        body: SafeArea(
          child: EmptyState(
            icon: Icons.error_outline,
            title: 'Deste açılamadı',
            message: 'Geçersiz deste bilgisi alındı.',
            action: FilledButton.icon(
              onPressed: Get.back,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Geri dön'),
            ),
          ),
        ),
      );
    }
    return Obx(() {
      final deck = controller.deckById(deckId);
      final cards = controller.cardsForDeck(deckId);
      if (deck == null) {
        return const Scaffold(
          body: EmptyState(
            icon: Icons.error_outline,
            title: 'Deste bulunamadı',
            message: 'Bu deste silinmiş olabilir.',
          ),
        );
      }
      final deckTagSet = <String>{};
      for (final card in cards) {
        deckTagSet.addAll(card.tags);
      }
      final deckTags = deckTagSet.toList()..sort();
      final visibleCards = _filterCards(cards, _query);
      final dueCount = reviewController.dueCount(deckId: deckId);
      return Scaffold(
        appBar: AppBar(
          title: Text(deck.name),
          subtitle: deck.description != null ? Text(deck.description!) : null,
        ),
        body: cards.isEmpty
            ? EmptyState(
                icon: Icons.note_add_outlined,
                title: 'Henüz kart yok',
                message:
                    'Bu desteye ilk soru-cevap kartını ekleyerek başlayın.',
                action: FilledButton.icon(
                  onPressed: () => _openForm(deckId),
                  icon: const Icon(Icons.add),
                  label: const Text('Kart ekle'),
                ),
              )
            : CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    sliver: SliverToBoxAdapter(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 820),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: _MetricCard(
                                      label: 'Toplam kart',
                                      value: cards.length,
                                      icon: Icons.style_outlined,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _MetricCard(
                                      label: 'Bugün bekleyen',
                                      value: dueCount,
                                      icon: Icons.schedule_outlined,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              TextField(
                                controller: _search,
                                onChanged: (value) =>
                                    setState(() => _query = value),
                                decoration: InputDecoration(
                                  labelText: 'Kartlarda ara',
                                  hintText: 'Soru, cevap veya etiket',
                                  prefixIcon: const Icon(Icons.search),
                                  suffixIcon: _query.isEmpty
                                      ? null
                                      : IconButton(
                                          tooltip: 'Aramayı temizle',
                                          onPressed: () {
                                            _search.clear();
                                            setState(() => _query = '');
                                          },
                                          icon: const Icon(Icons.close),
                                        ),
                                ),
                              ),
                              if (deckTags.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final tag in deckTags)
                                        FilterChip(
                                          label: Text('#$tag'),
                                          selected: _tagFilter == tag,
                                          onSelected: (_) => setState(() {
                                            _tagFilter = _tagFilter == tag
                                                ? null
                                                : tag;
                                          }),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (visibleCards.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'Kart bulunamadı',
                        message: 'Aramanla eşleşen soru veya cevap yok.',
                        action: TextButton.icon(
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Aramayı temizle'),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                      sliver: SliverList.separated(
                        itemCount: visibleCards.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final card = visibleCards[index];
                          return Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 820),
                              child: Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 10,
                                  ),
                                  title: Text(
                                    card.front,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          card.back,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (card.tags.isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 6,
                                            children: [
                                              for (final tag in card.tags)
                                                Chip(
                                                  label: Text('#$tag'),
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  materialTapTargetSize:
                                                      MaterialTapTargetSize
                                                          .shrinkWrap,
                                                ),
                                            ],
                                          ),
                                        ],
                                        const SizedBox(height: 6),
                                        Text(
                                          _cardInsightLabel(card.id),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: Theme.of(
                                                  context,
                                                ).colorScheme.outline,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  onTap: () =>
                                      _openForm(deckId, cardId: card.id),
                                  trailing: IconButton(
                                    tooltip: 'Kartı sil',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () =>
                                        _deleteCard(context, card.id),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
        bottomNavigationBar: cards.isEmpty
            ? null
            : SafeArea(
                minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: FilledButton.icon(
                  onPressed: dueCount == 0
                      ? () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Bu destede bugün tekrar bekleyen kart yok.',
                            ),
                          ),
                        )
                      : () => Get.toNamed(
                          AppConstants.reviewRoute,
                          arguments: deckId,
                          preventDuplicates: true,
                        ),
                  icon: const Icon(Icons.school_outlined),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      dueCount == 0
                          ? 'Bugün tekrar yok'
                          : 'Bugünkü tekrarı başlat ($dueCount)',
                    ),
                  ),
                ),
              ),
        floatingActionButton: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    FloatingActionButton(
                      onPressed: () => _openForm(deckId),
                      tooltip: 'Kart ekle',
                      child: const Icon(Icons.add),
                    ),
                    if (deck.description != null)
                      FloatingActionButton(
                        onPressed: () => _showDescriptionEditDialog(deckId),
                        tooltip: 'Açıklamayı düzenle',
                        child: const Icon(Icons.edit),
                      ),
                  ],
                ),
    });
  }

  List<AppCard> _filterCards(List<AppCard> cards, String query) {
    final normalized = normalizeForSearch(query.trim());
    var filtered = cards;
    if (normalized.isNotEmpty) {
      filtered = filtered
          .where(
            (card) =>
                normalizeForSearch(card.front).contains(normalized) ||
                normalizeForSearch(card.back).contains(normalized) ||
                card.tags.any(
                  (tag) => normalizeForSearch(tag).contains(normalized),
                ),
          )
          .toList(growable: false);
    }
    if (_tagFilter != null) {
      filtered = filtered
          .where((card) => hasTag(card.tags, _tagFilter!))
          .toList(growable: false);
    }
    return filtered;
  }

  /// Small, calm insight label for a card based on its SM-2 state.
  /// The values are approximate heuristics, not precise measurements.
  String _cardInsightLabel(String cardId) {
    final state = reviewController.reviewStateFor(cardId);
    if (isNewCard(state)) return 'Yeni kart · henüz tekrar edilmedi';
    final now = DateTime.now();
    final strength = memoryStrength(state, now).round();
    final riskLabel = switch (forgettingRiskBand(forgettingRisk(state, now))) {
      RiskBand.low => 'düşük',
      RiskBand.medium => 'orta',
      RiskBand.high => 'yüksek',
    };
    return 'Tahmini güç: $strength/100 · Risk: $riskLabel';
  }

  void _openForm(String deckId, {String? cardId}) => Get.toNamed(
    AppConstants.cardFormRoute,
    arguments: {'deckId': deckId, 'cardId': cardId},
    preventDuplicates: true,
  );

  Future<void> _showDescriptionEditDialog(String deckId) async {
    final deck = controller.deckById(deckId);
    final currentDesc = deck?.description ?? '';
    final controller = TextEditingController(text: currentDesc);
    final result = await Get.defaultDialog<String>(
      title: 'Açıklamayı Düzenle',
      content: TextFormField(
        controller: controller,
        autofocus: true,
        maxLines: 3,
        decoration: const InputDecoration(
          labelText: 'Açıklama',
          hintText: 'Deste açıklaması (isteğe bağlı)',
        ),
        validator: (value) =>
            value == null || value.trim().isEmpty ? 'Açıklama gerekli' : null,
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: ''),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () {
            if (controller.text.isNotEmpty) {
              Get.back(result: controller.text.trim());
            } else {
              Get.back(result: '');
            }
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
    if (result != null && result.isNotEmpty && context.mounted) {
      await controller.updateDeckById(deckId, result);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Açıklama güncellendi.')),
        );
      }
    }
  }

  Future<void> _deleteCard(BuildContext context, String cardId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Kart silinsin mi?'),
        content: const Text(
          'Bu kart ve tekrar geçmişi kalıcı olarak silinecek.',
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
      await controller.deleteCard(cardId);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Kart silindi.')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Kart silinemedi.')));
      }
    }
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$value', style: Theme.of(context).textTheme.titleLarge),
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}