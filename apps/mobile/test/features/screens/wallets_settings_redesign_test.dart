import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/ui/kbach_painter.dart';
import 'package:luymate/features/settings/presentation/settings_screen.dart';
import 'package:luymate/features/wallets/data/wallets_repository.dart';
import 'package:luymate/features/wallets/presentation/wallets_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/harness.dart';

void main() {
  testWidgets('wallets are drawn as silk cards with the kbach pattern', (tester) async {
    await pumpWith(
      tester,
      const WalletsScreen(),
      overrides: [
        walletsProvider.overrideWith(
          (ref) async => const [
            Wallet(id: 'k', name: 'សាច់ប្រាក់', balance: Money(12000, Currency.khr), archived: false),
            Wallet(id: 'u', name: 'ABA', balance: Money(100, Currency.usd), archived: true),
          ],
        ),
      ],
    );
    expect(find.byKey(const ValueKey('wallet-card-k')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('wallet-card-k')),
        matching: find.byWidgetPredicate((w) => w is CustomPaint && w.painter is KbachPainter),
      ),
      findsOneWidget,
    );
    expect(find.text('១២,០០០ ៛'), findsOneWidget);
    expect(find.text('បានទុកក្នុងបណ្ណសារ'), findsOneWidget);
  });

  testWidgets('settings offers the language as two pills', (tester) async {
    await pumpWith(tester, const SettingsScreen());
    expect(find.byType(SegmentedButton<String>), findsOneWidget);
    expect(find.text('ភាសាខ្មែរ'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
  });
}
