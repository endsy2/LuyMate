import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/theme/app_theme.dart';
import 'package:luymate/core/theme/palette.dart';
import 'package:luymate/core/ui/category_avatar.dart';
import 'package:luymate/core/ui/count_up_text.dart';
import 'package:luymate/core/ui/empty_state.dart';
import 'package:luymate/core/ui/lotus.dart';
import 'package:luymate/core/ui/money_coin.dart';
import 'package:luymate/core/ui/ornament_header.dart';
import 'package:luymate/core/ui/progress_ring.dart';
import 'package:luymate/core/ui/receipt_card.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpUi(
  WidgetTester tester,
  Widget child, {
  bool reduceMotion = false,
  double textScale = 1,
  Size size = const Size(400, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(size: size, disableAnimations: reduceMotion, textScaler: TextScaler.linear(textScale)),
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

String fmt(int minor) => Money(minor, Currency.khr).format(khmerDigits: true);

void main() {
  testWidgets('CountUpText ends on the exact formatted amount', (tester) async {
    await pumpUi(tester, CountUpText(minor: 12000, format: fmt));
    await tester.pumpAndSettle();
    expect(find.text('១២,០០០ ៛'), findsOneWidget);
  });

  testWidgets('CountUpText shows the final amount at once under reduce motion', (tester) async {
    await pumpUi(tester, CountUpText(minor: 12000, format: fmt), reduceMotion: true);
    expect(find.text('១២,០០០ ៛'), findsOneWidget);
  });

  test('ProgressRing colour: ok below 80%, warn up to 100%, over above', () {
    const c = LuyColors.light;
    expect(ProgressRing.colorFor(0.5, c), c.ok);
    expect(ProgressRing.colorFor(0.85, c), c.warn);
    expect(ProgressRing.colorFor(1.0, c), c.warn);
    expect(ProgressRing.colorFor(1.3, c), c.over);
  });

  test('Lotus blooms with progress: bud, half open, full bloom', () {
    expect(Lotus.petalsFor(0), 2);
    expect(Lotus.petalsFor(0.5), 5);
    expect(Lotus.petalsFor(1), 8);
    expect(Lotus.petalsFor(1.7), 8);
  });

  testWidgets('MoneyCoin fits a huge riel amount at 2x text in a small space', (tester) async {
    await pumpUi(
      tester,
      SizedBox(
        width: 160,
        child: MoneyCoin(
          money: const Money(999999999, Currency.khr),
          khmerDigits: true,
          label: 'រៀល',
          textKey: const ValueKey('coin-text'),
        ),
      ),
      textScale: 2,
      size: const Size(320, 640),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('coin-text')), findsOneWidget);
    expect(find.text('៩៩៩,៩៩៩,៩៩៩ ៛'), findsOneWidget);
  });

  testWidgets('EmptyState draws every kind of picture with its message', (tester) async {
    for (final art in EmptyArt.values) {
      await pumpUi(tester, EmptyState(art: art, message: 'មិនទាន់មានទិន្នន័យ ${art.name}'));
      expect(find.text('មិនទាន់មានទិន្នន័យ ${art.name}'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('ReceiptCard, stamp, header and avatar render without errors at 2x text', (tester) async {
    await pumpUi(
      tester,
      SingleChildScrollView(
        child: Column(
          children: [
            const OrnamentHeader(title: 'សួស្តី! ថ្ងៃនេះអ្នកចាយប៉ុន្មានហើយ?'),
            const ReceiptCard(child: Text('ចំណាយ ១២,០០០ ៛ (អាហារ)')),
            const StampMark(label: 'បានរក្សាទុក'),
            const CategoryAvatar(categoryKey: 'food'),
            const CategoryAvatar(categoryKey: 'not-a-category'),
            const CategoryAvatar(categoryKey: null),
            ProgressRing(value: 1.4, center: const Text('១៤០%')),
            const Lotus(progress: 0.5),
          ],
        ),
      ),
      textScale: 2,
      size: const Size(320, 640),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('បានរក្សាទុក'), findsOneWidget);
  });
}
