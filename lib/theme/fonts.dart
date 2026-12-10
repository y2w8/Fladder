import 'package:material_ui/material_ui.dart';

import 'package:fladder/providers/settings/font_settings_provider.dart';

class FladderFonts {
  static TextTheme rubikTextTheme([TextTheme? textTheme]) {
    return appTextTheme(textTheme: textTheme, fontFamily: FontSettingsModel.rubikFontId);
  }

  static TextTheme appTextTheme({
    TextTheme? textTheme,
    String? fontFamily,
  }) {
    final base = textTheme ?? ThemeData.light().textTheme;
    final resolvedFamily = FontSettingsModel.resolveFontFamily(
      fontFamily,
      defaultFontId: FontSettingsModel.rubikFontId,
    );
    final isRubik = resolvedFamily == FontSettingsModel.rubikFontId;
    final fallback = isRubik
        ? const ['ThmanyahSans']
        : const ['ThmanyahSans', FontSettingsModel.rubikFontId];

    TextStyle style(double? fontSize, int weightValue, FontWeight weight) {
      return TextStyle(
        fontFamily: resolvedFamily,
        fontFamilyFallback: fallback,
        fontSize: fontSize,
        fontWeight: isRubik ? null : weight,
        fontVariations: isRubik ? [FontVariation('wght', weightValue.toDouble())] : null,
      );
    }

    return TextTheme(
      displayLarge: style(base.displayLarge?.fontSize, 300, FontWeight.w300),
      displayMedium: style(base.displayMedium?.fontSize, 400, FontWeight.w400),
      displaySmall: style(base.displaySmall?.fontSize, 500, FontWeight.w500),
      headlineLarge: style(base.headlineLarge?.fontSize, 600, FontWeight.w600),
      headlineMedium: style(base.headlineMedium?.fontSize, 700, FontWeight.w700),
      headlineSmall: style(base.headlineSmall?.fontSize, 800, FontWeight.w800),
      titleLarge: style(base.titleLarge?.fontSize, 400, FontWeight.w400),
      titleMedium: style(base.titleMedium?.fontSize, 500, FontWeight.w500),
      titleSmall: style(base.titleSmall?.fontSize, 600, FontWeight.w600),
      bodyLarge: style(base.bodyLarge?.fontSize, 400, FontWeight.w400),
      bodyMedium: style(base.bodyMedium?.fontSize, 500, FontWeight.w500),
      bodySmall: style(base.bodySmall?.fontSize, 400, FontWeight.w400),
      labelLarge: style(base.labelLarge?.fontSize, 600, FontWeight.w600),
      labelMedium: style(base.labelMedium?.fontSize, 500, FontWeight.w500),
      labelSmall: style(base.labelSmall?.fontSize, 400, FontWeight.w400),
    );
  }
}
