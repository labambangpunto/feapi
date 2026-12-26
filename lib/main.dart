import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'controllers/theme_provider.dart';
import 'screens/main_screen.dart';
import 'utils/app_typography.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && Platform.isAndroid) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
  // Ubah CWD ke direktori binary berada
  if (Platform.isLinux || Platform.isWindows) {
    Directory.current = dirname(Platform.resolvedExecutable);
  }
  // Inisialisasi FFI untuk platform desktop (Windows/Linux)
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Muat preferensi tema sebelum runApp; default selalu mode terang.
  final prefs = await SharedPreferences.getInstance();
  final isDarkSaved = prefs.getBool(ThemeNotifier.isDarkPrefKey) ?? false;
  final initialThemeMode = isDarkSaved ? ThemeMode.dark : ThemeMode.light;

  runApp(
    ProviderScope(
      overrides: [initialThemeModeProvider.overrideWithValue(initialThemeMode)],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  static ThemeData _buildTheme(Brightness brightness) {
    const seedColor = Colors.blue;
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seedColor,
        brightness: brightness,
      ),
      fontFamily: AppTypography.fontFamily,
      textTheme: AppTypography.buildTextTheme(),
    );
  }

  static const double minDesktopViewportWidth = 420.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    return MaterialApp(
      title: 'Pencatat Keuangan',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        final platform = Theme.of(context).platform;
        final isDesktop =
            !kIsWeb &&
            (platform == TargetPlatform.windows ||
                platform == TargetPlatform.macOS ||
                platform == TargetPlatform.linux);
        if (!isDesktop) return child;

        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= minDesktopViewportWidth) {
              return child;
            }
            final mediaQuery = MediaQuery.of(context);
            return SingleChildScrollView(
              primary: false,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: minDesktopViewportWidth,
                height: constraints.maxHeight,
                child: MediaQuery(
                  data: mediaQuery.copyWith(
                    size: Size(minDesktopViewportWidth, constraints.maxHeight),
                  ),
                  child: child,
                ),
              ),
            );
          },
        );
      },
      home: const MainScreen(),
    );
  }
}
