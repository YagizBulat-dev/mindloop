import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../decks/presentation/widgets/empty_state.dart';
import '../controllers/search_controller.dart';
import '../logic/card_search.dart';

/// Global search over every card: front, back, tags and the deck name, with a
/// calm result list showing deck, snippet, memory strength and forgetting risk.
class GlobalSearchScreen extends GetView<GlobalSearchController> {
  const GlobalSearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Her yerde ara'),
        actions: [
          IconButton(
            tooltip: 'Etiketle filtrele',
            onPressed: controller.availableTags.isEmpty
                ? null
                : () => _showTagFilter(context),
            icon: const Icon(Icons.filter_alt_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: TextField(
                key: const ValueKey('global-search-field'),
                autofocus: true,
                onChanged: controller.onQueryChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Soru, cevap, etiket veya deste adı',
                  hintText: 'Örn. türkiye başkenti',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: Obx(
                    () => controller.query.value.isEmpty
                        ? const SizedBox.shrink()
                        : IconButton(
                            tooltip: 'Aramayı temizle',
                            onPressed: controller.clearQuery,
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
              ),
            ),
            Obx(() {
              final filter = controller.tagFilter.value;
              if (filter == null) return const SizedBox.shrink();
              return Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                  child: InputChip(
                    label: Text('#$filter'),
                    onDeleted: () => controller.setTagFilter(null),
                    deleteButtonTooltipMessage: 'Etiket filtresini kaldır',
                  ),
                ),
              );
            }),
            Expanded(child: Obx(() => _buildResults(context))),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(BuildContext context) {
    final query = controller.query.value.trim();
    if (query.isEmpty) {
      return const EmptyState(
        icon: Icons.search_rounded,
        title: 'Ne aramak istersin?',
        message:
            'Kartların ön/arka yüzü, etiketleri ve deste adları üzerinde '
            'büyük/küçük harf ve Türkçe karakter duyarlılığı olmadan arama yapılır.',
      );
    }
    final hits = controller.results;
    if (hits.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Sonuç bulunamadı',
        message: 'Farklı bir arama deneyebilir veya aramayı temizleyebilirsin.',
        action: TextButton.icon(
          onPressed: controller.clearQuery,
          icon: const Icon(Icons.refresh),
          label: const Text('Aramayı temizle'),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      itemCount: hits.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _SearchResultCard(hit: hits[index]),
    );
  }

  Future<void> _showTagFilter(BuildContext context) async {
    final tags = controller.availableTags.toList()..sort();
    final selected = await showModalBottomSheet<String?>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Etikete göre filtrele',
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in tags)
                    FilterChip(
                      label: Text('#$tag'),
                      selected: controller.tagFilter.value == tag,
                      onSelected: (_) => Navigator.of(sheetContext).pop(tag),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) controller.setTagFilter(selected);
  }
}

class _SearchResultCard extends StatelessWidget {
  const _SearchResultCard({required this.hit});

  final CardSearchHit hit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Get.toNamed(
          AppConstants.cardFormRoute,
          arguments: {'deckId': hit.card.deckId, 'cardId': hit.card.id},
          preventDuplicates: true,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.folder_outlined,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      hit.deckName,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                hit.card.front,
                style: theme.textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                hit.snippet,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (hit.card.tags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final tag in hit.card.tags)
                      Chip(
                        label: Text('#$tag'),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              Text(
                'Tahmini güç: ${hit.strengthLabel}/100 · Unutma riski: ${hit.riskLabel}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
