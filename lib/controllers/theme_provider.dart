import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Nilai awal [ThemeMode] yang dimuat sebelum [runApp] (default: mode terang).
final initialThemeModeProvider = Provider<ThemeMode>((ref) => ThemeMode.light);

class ThemeNotifier extends Notifier<ThemeMode> {
  static const String isDarkPrefKey = 'isDark';

  @override
  ThemeMode build() {
    return ref.watch(initialThemeModeProvider);
  }

  Future<void> toggleTheme(bool isDark) async {
    state = isDark ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(isDarkPrefKey, isDark);
  }
}

final themeProvider = NotifierProvider<ThemeNotifier, ThemeMode>(
  ThemeNotifier.new,
);
