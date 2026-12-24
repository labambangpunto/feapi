import 'package:material_ui/material_ui.dart';

class AppTypography {
  static const String fontFamily = 'Google Sans Flex';

  /// Variasi ROND (Roundness) sebesar 50% (rentang 0–100) untuk heading.
  static const List<FontVariation> headingFontVariations = [
    FontVariation('ROND', 50),
  ];

  /// Variasi font untuk judul AppBar: Bold (wght 700), sedikit lebar (wdth 112),
  /// italic/miring (slnt -10), dan ROND 60%.
  static const List<FontVariation> appBarHeadingFontVariations = [
    FontVariation('wght', 700),
    FontVariation('wdth', 112),
    FontVariation('slnt', -10),
    FontVariation('ROND', 60),
  ];

  static const TextStyle appBarHeadingStyle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    fontVariations: appBarHeadingFontVariations,
  );

  static TextTheme buildTextTheme() {
    const headingStyle = TextStyle(fontVariations: headingFontVariations);
    return const TextTheme(
      displayLarge: headingStyle,
      displayMedium: headingStyle,
      displaySmall: headingStyle,
      headlineLarge: headingStyle,
      headlineMedium: headingStyle,
      headlineSmall: headingStyle,
      titleLarge: headingStyle,
      titleMedium: headingStyle,
      titleSmall: headingStyle,
    );
  }
}
