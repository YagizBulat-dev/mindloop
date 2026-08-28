abstract final class AppConstants {
  static const String appName = 'Mindloop';
  static const String decksBox = 'decks';
  static const String cardsBox = 'cards';
  static const String reviewStatesBox = 'review_states';
  static const String reviewLogBox = 'review_log';
  static const String reviewQualityLogBox = 'review_quality_log';
  static const String preferencesBox = 'preferences';
  static const String dailyGoalBox = 'daily_goal';
  static const String dailyGoalSettingsBox = 'daily_goal_settings';
  static const String learningGoalBox = 'learning_goals';
  static const String learningSessionBox = 'learning_sessions';
  static const String themePreferenceKey = 'theme_preference';

  /// Legacy primitive key: `daily_goal_cards` holds a plain card-count int.
  static const String dailyGoalKey = 'daily_goal_cards';

  /// Typed [DailyGoal] key inside [dailyGoalSettingsBox].
  static const String dailyGoalModelKey = 'daily_goal_model';

  static const String homeRoute = '/home';
  static const String searchRoute = '/search';
  static const String decksRoute = '/decks';
  static const String deckDetailRoute = '/deck';
  static const String cardFormRoute = '/card-form';
  static const String reviewRoute = '/review';
  static const String statsRoute = '/stats';
  static const String settingsRoute = '/settings';
  static const String learningGoalsRoute = '/goals';
  static const String learningGoalFormRoute = '/goal-form';
}
