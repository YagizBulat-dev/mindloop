import 'dart:async';

import 'package:get/get.dart';

import '../../decks/data/models/app_card.dart';
import '../../decks/data/models/card_review_state.dart';
import '../../decks/data/models/deck.dart';
import '../logic/card_search.dart';

/// Provides the live data the search reads on every run. Kept as a function
/// so tests can inject plain data without any Hive/Get wiring.
typedef SearchDataProvider = Iterable<AppCard> Function();

/// Global card search controller. Debounces keystrokes, exposes the raw result
/// list and a tag filter, and cancels its [Timer] on [onClose] so nothing
/// outlives the controller.
class GlobalSearchController extends GetxController {
  GlobalSearchController({
    required this.data,
    required this.stateOf,
    required this.deckOf,
    this.debounceDuration = const Duration(milliseconds: 300),
  });

  final SearchDataProvider data;
  final CardReviewState? Function(String cardId) stateOf;
  final Deck? Function(String deckId) deckOf;
  final Duration debounceDuration;

  final RxString query = ''.obs;
  final RxList<CardSearchHit> results = <CardSearchHit>[].obs;
  final Rx<String?> tagFilter = Rx<String?>(null);
  final RxList<String> availableTags = <String>[].obs;

  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();
    _collectTags();
  }

  void _collectTags() {
    final tags = <String>{};
    for (final card in data()) {
      tags.addAll(card.tags);
    }
    availableTags.assignAll(tags);
  }

  void onQueryChanged(String value) {
    _debounce?.cancel();
    query.value = value;
    if (value.trim().isEmpty) {
      results.assignAll(<CardSearchHit>[]);
      return;
    }
    _debounce = Timer(debounceDuration, _runSearch);
  }

  void setTagFilter(String? tag) {
    _debounce?.cancel();
    tagFilter.value = tag;
    _runSearch();
  }

  void clearQuery() {
    _debounce?.cancel();
    query.value = '';
    tagFilter.value = null;
    results.assignAll(<CardSearchHit>[]);
  }

  /// Re-scans data (new cards/tags) without resetting the query.
  void reload() {
    _collectTags();
    _debounce?.cancel();
    _runSearch();
  }

  void _runSearch() {
    if (query.value.trim().isEmpty) {
      results.assignAll(<CardSearchHit>[]);
      return;
    }
    results.assignAll(
      searchCards(
        cards: data(),
        deckOf: deckOf,
        stateOf: stateOf,
        query: query.value,
        tagFilter: tagFilter.value,
      ),
    );
  }

  @override
  void onClose() {
    _debounce?.cancel();
    super.onClose();
  }
}
