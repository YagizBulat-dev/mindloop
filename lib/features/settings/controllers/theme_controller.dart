import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

import '../../../core/constants/app_constants.dart';

enum AppThemePreference { system, light, dark }

extension AppThemePreferenceX on AppThemePreference {
  ThemeMode get themeMode => switch (this) {
    AppThemePreference.system => ThemeMode.system,
    AppThemePreference.light => ThemeMode.light,
    AppThemePreference.dark => ThemeMode.dark,
  };

  String get label => switch (this) {
    AppThemePreference.system => 'Sistem ayarı',
    AppThemePreference.light => 'Açık',
    AppThemePreference.dark => 'Koyu',
  };
}

AppThemePreference parseThemePreference(String? value) =>
    AppThemePreference.values.firstWhere(
      (preference) => preference.name == value,
      orElse: () => AppThemePreference.system,
    );

class ThemeController extends GetxController {
  ThemeController(this._preferencesBox)
    : preference = parseThemePreference(
        _preferencesBox.get(AppConstants.themePreferenceKey),
      ).obs;

  final Box<String> _preferencesBox;
  final Rx<AppThemePreference> preference;

  ThemeMode get themeMode => preference.value.themeMode;

  Future<void> setPreference(AppThemePreference value) async {
    if (preference.value == value) return;
    final previous = preference.value;
    preference.value = value;
    Get.changeThemeMode(value.themeMode);
    try {
      await _preferencesBox.put(AppConstants.themePreferenceKey, value.name);
    } catch (_) {
      preference.value = previous;
      Get.changeThemeMode(previous.themeMode);
      rethrow;
    }
  }
}
