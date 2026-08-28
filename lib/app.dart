import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/decks/presentation/screens/card_form_screen.dart';
import 'features/decks/presentation/screens/deck_detail_screen.dart';
import 'features/decks/presentation/screens/decks_screen.dart';
import 'features/goals/presentation/screens/learning_goal_form_screen.dart';
import 'features/goals/presentation/screens/learning_goals_screen.dart';
import 'features/home/presentation/home_shell.dart';
import 'features/review/presentation/review_screen.dart';
import 'features/search/presentation/global_search_screen.dart';
import 'features/stats/presentation/stats_screen.dart';
import 'features/settings/controllers/theme_controller.dart';
import 'features/settings/presentation/settings_screen.dart';

class MindloopApp extends StatelessWidget {
  const MindloopApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();
    return Obx(
      () => GetMaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeController.themeMode,
        initialRoute: AppConstants.homeRoute,
        getPages: [
          GetPage(name: AppConstants.homeRoute, page: () => const HomeShell()),
          GetPage(
            name: AppConstants.searchRoute,
            page: () => const GlobalSearchScreen(),
          ),
          GetPage(
            name: AppConstants.decksRoute,
            page: () => const DecksScreen(),
          ),
          GetPage(
            name: AppConstants.deckDetailRoute,
            page: () => const DeckDetailScreen(),
          ),
          GetPage(
            name: AppConstants.cardFormRoute,
            page: () => const CardFormScreen(),
          ),
          GetPage(
            name: AppConstants.reviewRoute,
            page: () => const ReviewScreen(),
          ),
          GetPage(
            name: AppConstants.statsRoute,
            page: () => const StatsScreen(),
          ),
          GetPage(
            name: AppConstants.settingsRoute,
            page: () => const SettingsScreen(),
          ),
          GetPage(
            name: AppConstants.learningGoalsRoute,
            page: () => const LearningGoalsScreen(),
          ),
          GetPage(
            name: AppConstants.learningGoalFormRoute,
            page: () => const LearningGoalFormScreen(),
          ),
        ],
      ),
    );
  }
}
