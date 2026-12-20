import 'package:material_ui/material_ui.dart';

/// Shared design tokens. Khmer script needs extra line height so stacked
/// vowels and subscript consonants are not clipped.
abstract final class AppTheme {
  static const fontFamily = 'NotoSansKhmer';
  static const _seed = Color(0xFF0F766E); // teal: calm, finance-neutral

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: _seed, brightness: brightness);
    final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: fontFamily);
    return base.copyWith(
      textTheme: base.textTheme
          .apply(fontFamily: fontFamily)
          .copyWith(
            bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.6),
            bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.6),
            titleMedium: base.textTheme.titleMedium?.copyWith(height: 1.5),
          ),
      cardTheme: const CardThemeData(margin: EdgeInsets.zero),
    );
  }
}
