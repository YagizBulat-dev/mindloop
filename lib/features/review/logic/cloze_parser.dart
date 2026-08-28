/// Pure-functional parser for Anki-style cloze deletions.
///
/// Syntax recognised:
///   {{1::answer}}  → single gap
///   {{2::answer}}  → second gap
///   (numbers are for grouping; currently all gaps are treated independently)
///
/// Example:
///   Input:  "The capital of Turkey is {{1::Istanbul}}"
///   Output: gaps = [ClozeGap(index: 1, answer: "Istanbul")]
///           rendered = "The capital of Turkey is ______"

/// One blank/gap found in a cloze sentence.
class ClozeGap {
  const ClozeGap({required this.index, required this.answer});

  /// The ordinal number from the cloze syntax (e.g. 1 in `{{1::...}}`).
  final int index;

  /// The hidden answer text.
  final String answer;
}

/// Result of parsing a cloze string.
class ClozeParseResult {
  const ClozeParseResult({required this.gaps, required this.rendered});

  /// All gaps found, in order of appearance.
  final List<ClozeGap> gaps;

  /// The display string with each `{{n::answer}}` replaced by `______`.
  final String rendered;
}

/// Parses a [text] containing `{{n::answer}}` markers.
///
/// Each marker is replaced by `______` in [ClozeParseResult.rendered].
/// The extracted answers are collected into [ClozeParseResult.gaps].
///
/// Returns a clean result with an empty gap list when no cloze markers exist.
ClozeParseResult parseCloze(String text) {
  // Pattern: {{ number :: content }}
  // The number and content are captured.
  final regex = RegExp(r'\{\{(\d+)::(.+?)\}\}');
  final matches = regex.allMatches(text).toList();

  if (matches.isEmpty) {
    return ClozeParseResult(gaps: const [], rendered: text);
  }

  final gaps = <ClozeGap>[];
  for (final match in matches) {
    final index = int.parse(match.group(1)!);
    final answer = match.group(2)!;
    gaps.add(ClozeGap(index: index, answer: answer));
  }

  final rendered = text.replaceAll(regex, '______');

  return ClozeParseResult(gaps: gaps, rendered: rendered);
}
