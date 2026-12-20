import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/theme/app_theme.dart';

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
}
