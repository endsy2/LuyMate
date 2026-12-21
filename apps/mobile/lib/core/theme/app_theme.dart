import 'package:material_ui/material_ui.dart';

import 'palette.dart';

/// Shared design tokens. Khmer script needs extra line height so stacked
/// vowels and subscript consonants are not clipped.
abstract final class AppTheme {
  static const fontFamily = 'NotoSansKhmer';

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: LuyPalette.indigo, brightness: brightness).copyWith(
      primary: dark ? LuyPalette.indigoMist : LuyPalette.indigo,
      onPrimary: dark ? const Color(0xFF1A1D5C) : Colors.white,
      secondary: dark ? LuyPalette.saffronSoft : LuyPalette.saffron,
      onSecondary: LuyPalette.inkOnSaffron,
      tertiary: dark ? LuyPalette.lotusSoft : LuyPalette.lotus,
      onTertiary: dark ? const Color(0xFF3D0A1E) : Colors.white,
      surface: dark ? LuyPalette.indigoDeep : LuyPalette.sand,
      onSurface: dark ? const Color(0xFFECE8F5) : LuyPalette.ink,
      surfaceContainerLow: dark ? const Color(0xFF1C1C38) : const Color(0xFFF6F0E4),
      surfaceContainer: dark ? const Color(0xFF222244) : const Color(0xFFF1EADC),
      surfaceContainerHighest: dark ? const Color(0xFF2C2C52) : const Color(0xFFE9E0CE),
      error: dark ? LuyPalette.chiliSoft : LuyPalette.chili,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: fontFamily);
    final text = base.textTheme.apply(fontFamily: fontFamily);
    final radius = BorderRadius.circular(16);
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      extensions: [dark ? LuyColors.dark : LuyColors.light],
      textTheme: text.copyWith(
        bodyLarge: text.bodyLarge?.copyWith(height: 1.6),
        bodyMedium: text.bodyMedium?.copyWith(height: 1.6),
        bodySmall: text.bodySmall?.copyWith(height: 1.5),
        titleMedium: text.titleMedium?.copyWith(height: 1.5, fontWeight: FontWeight.w700),
        titleLarge: text.titleLarge?.copyWith(height: 1.5, fontWeight: FontWeight.w700),
        headlineSmall: text.headlineSmall?.copyWith(height: 1.5, fontWeight: FontWeight.w700),
        headlineMedium: text.headlineMedium?.copyWith(height: 1.5, fontWeight: FontWeight.w700),
        labelLarge: text.labelLarge?.copyWith(height: 1.5, fontWeight: FontWeight.w700),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(height: 1.5, fontWeight: FontWeight.w700, color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(shape: const StadiumBorder(), minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        // Underline-style borders keep a floating Khmer label inside the fill (an outline puts it on the edge).
        border: UnderlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
        enabledBorder: UnderlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
        focusedBorder: UnderlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(shape: const StadiumBorder()),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.secondary.withValues(alpha: 0.35),
        labelTextStyle: WidgetStatePropertyAll(text.labelMedium?.copyWith(height: 1.5)),
        height: 76,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
    );
  }
}
