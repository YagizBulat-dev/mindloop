import '../../../core/utils/normalization.dart';
import '../../decks/data/models/app_card.dart';

/// Severity of a single card-quality issue. Only truly required fields are
/// allowed to [block]; everything else is a soft, never-blocking [warning].
enum CardQualitySeverity {
  /// No problem worth mentioning.
  ok,

  /// Something worth improving; must never prevent saving.
  warning,

  /// Something that prevents saving (only required empty fields today).
  block,
}

/// One finding produced by the card-quality analysis.
class CardQualityIssue {
  const CardQualityIssue({
    required this.code,
    required this.severity,
    required this.message,
  });

  /// Stable machine-readable identifier (e.g. `front_too_long`).
  final String code;

  final CardQualitySeverity severity;

  /// Calm, constructive Turkish guidance.
  final String message;
}

/// Tunable length thresholds for the soft checks.
class CardQualityThresholds {
  const CardQualityThresholds({
    this.minFrontChars = 3,
    this.maxFrontChars = 200,
    this.maxBackChars = 500,
  });

  /// Minimum trimmed front length before it is flagged as "too short".
  final int minFrontChars;

  /// Maximum front length; longer fronts get a soft reminder.
  final int maxFrontChars;

  /// Maximum back length; longer backs get a soft reminder.
  final int maxBackChars;
}

/// Outcome of a card-quality analysis.
class CardQualityResult {
  const CardQualityResult(this.issues);

  final List<CardQualityIssue> issues;

  bool get hasBlocking =>
      issues.any((issue) => issue.severity == CardQualitySeverity.block);

  bool get hasWarnings =>
      issues.any((issue) => issue.severity == CardQualitySeverity.warning);

  bool get isClean => issues.isEmpty;

  CardQualitySeverity get overallSeverity {
    if (hasBlocking) return CardQualitySeverity.block;
    if (hasWarnings) return CardQualitySeverity.warning;
    return CardQualitySeverity.ok;
  }
}

/// Pure, offline card-quality analysis. AI-free by design: every check is a
/// deterministic heuristic so the result is stable, testable and never blocks
/// the user beyond the existing required-empty validation.
///
/// Checks:
/// - empty front / empty back → block (mirrors the form's required rule)
/// - front shorter than [thresholds.minFrontChars] → warning
/// - front / back longer than the thresholds → warning
/// - duplicate front (case/trim/diacritic normalized) among [siblings],
///   ignoring [exclude] → warning
CardQualityResult analyzeCardQuality({
  required String front,
  required String back,
  Iterable<AppCard>? siblings,
  AppCard? exclude,
  CardQualityThresholds thresholds = const CardQualityThresholds(),
}) {
  final issues = <CardQualityIssue>[];
  final trimmedFront = front.trim();
  final trimmedBack = back.trim();

  if (trimmedFront.isEmpty) {
    issues.add(
      const CardQualityIssue(
        code: 'front_empty',
        severity: CardQualitySeverity.block,
        message: 'Ön yüz boş bırakılamaz.',
      ),
    );
  }
  if (trimmedBack.isEmpty) {
    issues.add(
      const CardQualityIssue(
        code: 'back_empty',
        severity: CardQualitySeverity.block,
        message: 'Arka yüz boş bırakılamaz.',
      ),
    );
  }

  if (trimmedFront.isNotEmpty &&
      trimmedFront.runes.length < thresholds.minFrontChars) {
    issues.add(
      const CardQualityIssue(
        code: 'front_too_short',
        severity: CardQualitySeverity.warning,
        message:
            'Ön yüz çok kısa görünüyor. Kısa bir soru veya ipucu eklemek '
            'hatırlamayı kolaylaştırır.',
      ),
    );
  }
  if (trimmedFront.runes.length > thresholds.maxFrontChars) {
    issues.add(
      const CardQualityIssue(
        code: 'front_too_long',
        severity: CardQualitySeverity.warning,
        message:
            'Ön yüz oldukça uzun. Tek fikre odaklı kısa bir soru daha kalıcı '
            'olur.',
      ),
    );
  }
  if (trimmedBack.runes.length > thresholds.maxBackChars) {
    issues.add(
      const CardQualityIssue(
        code: 'back_too_long',
        severity: CardQualitySeverity.warning,
        message:
            'Arka yüz oldukça uzun. Kısa ve net bir cevap daha kolay tekrar '
            'edilir.',
      ),
    );
  }

  final normalizedFront = normalizeForSearch(trimmedFront);
  if (normalizedFront.isNotEmpty && siblings != null) {
    for (final sibling in siblings) {
      if (exclude != null && sibling.id == exclude.id) continue;
      if (normalizeForSearch(sibling.front.trim()) == normalizedFront) {
        issues.add(
          const CardQualityIssue(
            code: 'duplicate_front',
            severity: CardQualitySeverity.warning,
            message:
                'Bu soru destede başka bir kartta da var. Benzer kartları '
                'birleştirmeyi düşünebilirsin.',
          ),
        );
        break;
      }
    }
  }

  return CardQualityResult(issues);
}
