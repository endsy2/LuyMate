// Redesign polish (2026-12-21): status line, finished goals, archived wallets, reduced motion.
import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/ui/kbach_painter.dart';
import 'package:luymate/core/ui/ornament_app_bar.dart';
import 'package:luymate/features/assistant/application/voice_recorder.dart';
import 'package:luymate/features/assistant/presentation/voice_input_button.dart';
import 'package:luymate/features/goals/data/goals_repository.dart';
import 'package:luymate/features/goals/presentation/goals_screen.dart';
import 'package:luymate/features/home/data/analytics_repository.dart';
import 'package:luymate/features/home/data/health_repository.dart';
import 'package:luymate/features/home/presentation/home_screen.dart';
import 'package:luymate/features/transactions/application/history_controller.dart';
import 'package:luymate/features/wallets/data/wallets_repository.dart';
import 'package:luymate/features/wallets/presentation/wallets_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/harness.dart';

class _EmptyHistory extends HistoryController {
  @override
  HistoryState build() => const HistoryState(done: true);
}

class _SilentRecorder extends VoiceRecorder {
  @override
  Future<bool> hasPermission() async => true;
  @override
  Future<void> start() async {}
  @override
  Future<void> cancel() async {}
}

SavingsGoal goal(String id, int saved) => SavingsGoal.fromJson({
  'id': id,
  'name': 'ម៉ូតូ',
  'currency': 'USD',
  'targetMinor': 100000,
  'savedMinor': saved,
  'remainingMinor': 100000 - saved,
  'targetDate': null,
});

void main() {
  for (final (online, shown) in [(true, false), (false, true)]) {
    testWidgets('Home shows the server line only when it is offline (online: $online)', (tester) async {
      await pumpWith(
        tester,
        const HomeScreen(),
        overrides: [
          apiHealthProvider.overrideWith((ref) async => online),
          dailySummaryProvider.overrideWith((ref) async => DailySummary.empty()),
          historyControllerProvider.overrideWith(_EmptyHistory.new),
        ],
      );
      expect(find.text('មិនដំណើរការ'), shown ? findsOneWidget : findsNothing);
      expect(find.text('ដំណើរការ'), findsNothing);
    });
  }

  testWidgets('a finished goal offers no "add savings"; an open one does', (tester) async {
    await pumpWith(
      tester,
      const GoalsScreen(),
      overrides: [
        goalsProvider.overrideWith((ref) async => [goal('done', 100000), goal('open', 30000)]),
      ],
    );
    expect(
      find.descendant(of: find.byKey(const ValueKey('goal-done')), matching: find.text('បន្ថែមការសន្សំ')),
      findsNothing,
    );
    expect(
      find.descendant(of: find.byKey(const ValueKey('goal-open')), matching: find.text('បន្ថែមការសន្សំ')),
      findsOneWidget,
    );
  });

  testWidgets('an archived wallet is not faded (full-contrast text)', (tester) async {
    await pumpWith(
      tester,
      const WalletsScreen(),
      overrides: [
        walletsProvider.overrideWith(
          (ref) async => const [Wallet(id: 'old', name: 'ចាស់', balance: Money(0, Currency.khr), archived: true)],
        ),
      ],
    );
    final card = find.byKey(const ValueKey('wallet-card-old'));
    expect(card, findsOneWidget);
    expect(find.ancestor(of: card, matching: find.byType(Opacity)), findsNothing);
  });

  testWidgets('screens opened over the tabs carry the kbach weave in their app bar', (tester) async {
    await pumpWith(
      tester,
      const WalletsScreen(),
      overrides: [walletsProvider.overrideWith((ref) async => const <Wallet>[])],
    );
    final weave = find.descendant(
      of: find.byType(OrnamentAppBar),
      matching: find.byWidgetPredicate((w) => w is CustomPaint && w.painter is KbachPainter),
    );
    expect(weave, findsOneWidget);
  });

  testWidgets('with reduce motion the recording waveform stands still', (tester) async {
    await pumpWith(
      tester,
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Scaffold(body: VoiceInputButton()),
      ),
      overrides: [voiceRecorderProvider.overrideWithValue(_SilentRecorder())],
    );
    await tester.tap(find.byKey(const ValueKey('voice-start')));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    List<double> heights() => [
      for (final e in find.byType(AnimatedContainer).evaluate())
        (e.widget as AnimatedContainer).constraints?.maxHeight ?? 0,
    ];
    final before = heights();
    expect(before, isNotEmpty);
    // The bars follow a real stopwatch, so let real time pass, then rebuild.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2200)));
    await tester.pump(const Duration(seconds: 2));
    expect(heights(), before);
    for (final e in find.byType(AnimatedContainer).evaluate()) {
      expect((e.widget as AnimatedContainer).duration, Duration.zero);
    }
    await tester.tap(find.byTooltip('បោះបង់'));
    await tester.pumpAndSettle();
  });
}
