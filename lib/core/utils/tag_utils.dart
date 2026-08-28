import 'normalization.dart';

/// Normalizes raw tag input: strips leading `#`, trims, lowercases and drops
/// empty and duplicate values, preserving first-seen order. Commas/semicolons
/// inside a single entry are treated as separators.
List<String> normalizeTags(Iterable<String> raw) {
  final seen = <String>{};
  final result = <String>[];
  for (final entry in raw) {
    for (final part in entry.split(RegExp(r'[,;]'))) {
      var tag = part.trim();
      while (tag.startsWith('#')) {
        tag = tag.substring(1);
      }
      while (tag.endsWith('#')) {
        tag = tag.substring(0, tag.length - 1);
      }
      tag = tag.trim().toLowerCase();
      if (tag.isEmpty) continue;
      if (seen.add(tag)) result.add(tag);
    }
  }
  return result;
}

/// Whether [tags] contains a tag equal to [query], ignoring case, diacritics
/// and surrounding whitespace. Used by tag filters and tag-based scoping.
bool hasTag(Iterable<String> tags, String query) {
  final normalized = normalizeForSearch(query.trim());
  if (normalized.isEmpty) return false;
  return tags.any((tag) => normalizeForSearch(tag) == normalized);
}
