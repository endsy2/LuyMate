import 'dart:io';
import 'package:material_ui/material_ui.dart' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/theme/app_theme.dart';
import 'package:luymate/core/theme/palette.dart';

void main() {
  test('theme uses Noto Sans Khmer with roomy line height', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      expect(theme.textTheme.bodyMedium!.fontFamily, 'NotoSansKhmer');
      expect(theme.textTheme.bodyMedium!.height, greaterThanOrEqualTo(1.5));
    }
  });

  test('font files and OFL licence are bundled and declared', () {
    for (final f in ['NotoSansKhmer-Regular.ttf', 'NotoSansKhmer-Bold.ttf', 'OFL.txt']) {
      expect(File('assets/fonts/$f').existsSync(), isTrue, reason: f);
    }
    expect(File('assets/fonts/OFL.txt').readAsStringSync(), contains('SIL Open Font License'));
    expect(File('pubspec.yaml').readAsStringSync(), contains('asset: assets/fonts/NotoSansKhmer-Regular.ttf'));
  });

  test('LuyMate palette keeps text readable (WCAG AA) in light and dark', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      final s = theme.colorScheme;
      final luy = theme.extension<LuyColors>()!;
      final mode = theme.brightness.name;
      expect(contrastRatio(s.onSurface, s.surface), greaterThanOrEqualTo(4.5), reason: '$mode onSurface');
      expect(contrastRatio(s.onPrimary, s.primary), greaterThanOrEqualTo(4.5), reason: '$mode onPrimary');
      expect(contrastRatio(s.onSecondary, s.secondary), greaterThanOrEqualTo(4.5), reason: '$mode onSecondary');
      expect(contrastRatio(luy.over, s.surface), greaterThanOrEqualTo(3), reason: '$mode over');
      expect(contrastRatio(luy.ok, s.surface), greaterThanOrEqualTo(3), reason: '$mode ok');
      expect(contrastRatio(luy.onReceipt, luy.receipt), greaterThanOrEqualTo(4.5), reason: '$mode receipt');
    }
  });

  test('contrastRatio matches the WCAG formula', () {
    expect(contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)), closeTo(21, 0.01));
    expect(contrastRatio(const Color(0xFF777777), const Color(0xFFFFFFFF)), closeTo(4.48, 0.02));
  });
}
