import 'package:get/get.dart';

/// Shared reactive invalidation signal for data that affects due-card counts.
class DueCountRevision {
  final RxInt revision = 0.obs;

  void invalidate() => revision.value += 1;
}
