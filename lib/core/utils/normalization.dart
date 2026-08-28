/// Lightweight, dependency-free text normalization used for case- and
/// diacritic-insensitive matching (search, duplicate detection, tag lookup).
library;

/// Single-code-unit replacements for common Latin/Turkish diacritics so that
/// e.g. "Türkçe", "turkcE" and "türkçe" all normalize to the same token.
const Map<String, String> _diacriticMap = {
  'ç': 'c',
  'ğ': 'g',
  'ı': 'i',
  'ö': 'o',
  'ş': 's',
  'ü': 'u',
  'â': 'a',
  'î': 'i',
  'û': 'u',
  'ê': 'e',
  'à': 'a',
  'á': 'a',
  'ä': 'a',
  'ã': 'a',
  'å': 'a',
  'è': 'e',
  'é': 'e',
  'ë': 'e',
  'ì': 'i',
  'í': 'i',
  'ï': 'i',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ù': 'u',
  'ú': 'u',
  'ñ': 'n',
};

/// Lowercases and strips the diacritics above. Every input character maps to
/// exactly one output character, so substring indices stay stable between the
/// raw and the normalized form (used for snippet extraction).
String normalizeForSearch(String input) {
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_diacriticMap[char] ?? char);
  }
  return buffer.toString();
}
