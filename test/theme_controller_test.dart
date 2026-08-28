import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindloop/core/constants/app_constants.dart';
import 'package:mindloop/features/settings/controllers/theme_controller.dart';

void main() {
  late Directory directory;
  late Box<String> preferencesBox;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('mindloop_theme_test_');
    Hive.init(directory.path);
    preferencesBox = await Hive.openBox<String>('preferences_test');
  });

  setUp(() async {
    await preferencesBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('geçersiz veya boş tercih sistem temasına döner', () {
    expect(parseThemePreference(null), AppThemePreference.system);
    expect(parseThemePreference('unknown'), AppThemePreference.system);
  });

  test('kayıtlı tercih yüklenir ve yeni tercih kalıcı olur', () async {
    await preferencesBox.put(AppConstants.themePreferenceKey, 'dark');
    final controller = ThemeController(preferencesBox);

    expect(controller.preference.value, AppThemePreference.dark);
    expect(controller.themeMode, ThemeMode.dark);

    await controller.setPreference(AppThemePreference.light);

    expect(controller.themeMode, ThemeMode.light);
    expect(
      preferencesBox.get(AppConstants.themePreferenceKey),
      AppThemePreference.light.name,
    );
  });
}
