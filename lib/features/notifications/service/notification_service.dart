/// Abstraction over the platform local-notification backend. Controllers and
/// the UI depend only on this interface so tests can inject a fake and no
/// platform channel is ever touched from a unit test.
abstract class NotificationService {
  /// Returns true when the underlying platform plugin initialized. Never
  /// throws; failures are reported via [initError].
  Future<bool> initialize();

  /// Null when initialization succeeded; otherwise a human-readable reason.
  String? get initError;

  /// Whether [initialize] succeeded (or the platform is a graceful no-op).
  bool get isReady;

  /// Last failure message from a scheduling/cancelling call, if any.
  String? get lastError;

  /// Requests the OS notification permission. Returns false when denied,
  /// unsupported or failed.
  Future<bool> requestPermission();

  /// Replaces the single daily reminder (same id, schedule/replace). Content
  /// is derived from [dueCount]/[estimatedMinutes]; a zero [dueCount] cancels
  /// instead of scheduling. Returns false on any platform failure.
  Future<bool> scheduleDailyReminder({
    required int hour,
    required int minute,
    required int dueCount,
    required int estimatedMinutes,
  });

  /// Cancels the daily reminder (idempotent).
  Future<bool> cancelDailyReminder();
}
