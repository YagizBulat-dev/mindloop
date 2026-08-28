import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app.dart';
import 'core/constants/app_constants.dart';
import 'core/reactive/due_count_revision.dart';
import 'features/card_quality/service/card_coach_service.dart';
import 'features/decks/controllers/deck_controller.dart';
import 'features/decks/data/models/app_card.dart';
import 'features/decks/data/models/card_review_state.dart';
import 'features/decks/data/models/deck.dart';
import 'features/goals/controllers/daily_goal_controller.dart';
import 'features/goals/controllers/learning_goal_controller.dart';
import 'features/goals/data/models/daily_goal.dart';
import 'features/goals/data/models/daily_goal_mode_adapter.dart';
import 'features/goals/data/models/learning_goal.dart';
import 'features/notifications/controllers/notification_settings_controller.dart';
import 'features/notifications/logic/notification_content.dart';
import 'features/notifications/service/local_notification_service.dart';
import 'features/notifications/service/notification_service.dart';
import 'features/review/controllers/learning_session_controller.dart';
import 'features/review/controllers/review_controller.dart';
import 'features/review/data/models/learning_session.dart';
import 'features/review/data/models/session_mode_adapter.dart';
import 'features/search/controllers/search_controller.dart';
import 'features/stats/controllers/stats_controller.dart';
import 'features/settings/controllers/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  GoogleFonts.config.allowRuntimeFetching = false;
  Hive
    ..registerAdapter(DeckAdapter())
    ..registerAdapter(AppCardAdapter())
    ..registerAdapter(CardReviewStateAdapter())
    ..registerAdapter(DailyGoalModeAdapter())
    ..registerAdapter(DailyGoalAdapter())
    ..registerAdapter(LearningGoalAdapter())
    ..registerAdapter(SessionModeAdapter())
    ..registerAdapter(LearningSessionAdapter());

  final deckBox = await Hive.openBox<Deck>(AppConstants.decksBox);
  final cardBox = await Hive.openBox<AppCard>(AppConstants.cardsBox);
  final reviewBox = await Hive.openBox<CardReviewState>(
    AppConstants.reviewStatesBox,
  );
  final reviewLogBox = await Hive.openBox<int>(AppConstants.reviewLogBox);
  final reviewQualityLogBox = await Hive.openBox<int>(
    AppConstants.reviewQualityLogBox,
  );

  /// Legacy primitive goal box (`daily_goal_cards`) kept untouched so old
  /// data migrates cleanly; the typed goal lives in [AppConstants.dailyGoalSettingsBox].
  final dailyGoalBox = await Hive.openBox<int>(AppConstants.dailyGoalBox);
  final dailyGoalSettingsBox = await Hive.openBox<DailyGoal>(
    AppConstants.dailyGoalSettingsBox,
  );
  final learningGoalBox = await Hive.openBox<LearningGoal>(
    AppConstants.learningGoalBox,
  );
  final learningSessionBox = await Hive.openBox<LearningSession>(
    AppConstants.learningSessionBox,
  );
  final preferencesBox = await Hive.openBox<String>(
    AppConstants.preferencesBox,
  );

  final dueCountRevision = DueCountRevision();
  final dailyGoalController = DailyGoalController(
    dailyGoalBox,
    reviewLogBox,
    dueCountRevision,
    dailyGoalSettingsBox,
  );
  final learningGoalController = LearningGoalController(learningGoalBox);
  final learningSessionController = LearningSessionController(
    learningSessionBox,
  );
  Get.put(
    DeckController(deckBox, cardBox, reviewBox, dueCountRevision),
    permanent: true,
  );
  final reviewController = ReviewController(
    cardBox,
    reviewBox,
    reviewLogBox,
    dueCountRevision,
    reviewQualityLogBox,
    learningSessionController,
  );
  Get.put(reviewController, permanent: true);
  Get.put(
    StatsController(
      deckBox,
      cardBox,
      reviewBox,
      reviewLogBox,
      dailyGoalBox,
      reviewQualityLogBox,
      dueCountRevision,
      sessionBox: learningSessionBox,
      dailyGoalController: dailyGoalController,
    ),
    permanent: true,
  );
  Get.put(ThemeController(preferencesBox), permanent: true);
  Get.put(dailyGoalController, permanent: true);
  Get.put(learningGoalController, permanent: true);
  Get.put(learningSessionController, permanent: true);

  // Card coach (DI slot): offline heuristics today; a remote provider can be
  // registered here later without touching the model or the UI.
  Get.put<CardCoachService>(LocalHeuristicCardCoach(), permanent: true);

  // Global search reads the same Hive boxes as the other controllers.
  Get.put(
    GlobalSearchController(
      data: () => cardBox.values,
      stateOf: (cardId) => reviewBox.get(cardId),
      deckOf: (deckId) => deckBox.get(deckId),
    ),
    permanent: true,
  );

  // Local notifications: opt-in, default off. Platform init failure is caught
  // and reported through the service instead of breaking startup.
  final notificationService = LocalNotificationService();
  try {
    await notificationService.initialize();
  } catch (_) {
    // The service already reports initError; startup must never crash here.
  }
  Get.put<NotificationService>(notificationService, permanent: true);
  final notificationController = NotificationSettingsController(
    preferencesBox,
    notificationService,
  );
  Get.put(notificationController, permanent: true);
  try {
    final summary = reviewController.todaySummary();
    await notificationController.refreshReminder(
      dueCount: summary.total,
      estimatedMinutes: estimateReminderMinutes(summary.total),
    );
  } catch (_) {
    // A failed reminder refresh is never fatal.
  }

  runApp(const MindloopApp());
}
