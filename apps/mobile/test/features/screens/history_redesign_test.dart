import 'package:flutter_test/flutter_test.dart';
import 'package:luymate/core/money/money.dart';
import 'package:luymate/core/ui/category_avatar.dart';
import 'package:luymate/core/ui/empty_state.dart';
import 'package:luymate/features/categories/data/categories_repository.dart';
import 'package:luymate/features/categories/presentation/category_picker.dart';
import 'package:luymate/features/transactions/application/history_controller.dart';
import 'package:luymate/features/transactions/data/transactions_repository.dart';
import 'package:luymate/features/transactions/presentation/history_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/harness.dart';

class FakeHistory extends HistoryController {
  FakeHistory(this.items);
  final List<Txn> items;
  @override
  HistoryState build() => HistoryState(items: items, done: true);
}

Txn tx(String id, String cat, {String type = 'expense'}) => Txn(
  id: id,
  walletId: 'w',
  type: type,
  money: const Money(12000, Currency.khr),
  categoryKey: cat,
  localDate: '2026-12-20',
);

const cats = [
  Category(key: 'food', kind: 'expense', nameKm: 'អាហារ', nameEn: 'Food'),
  Category(key: 'transport', kind: 'expense', nameKm: 'ការធ្វើដំណើរ', nameEn: 'Transport'),
  Category(key: 'salary', kind: 'income', nameKm: 'ប្រាក់ខែ', nameEn: 'Salary'),
];

void main() {
  testWidgets('an empty history shows a drawn empty state', (tester) async {
    await pumpWith(
      tester,
      const HistoryScreen(),
      overrides: [historyControllerProvider.overrideWith(() => FakeHistory(const []))],
    );
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.text('មិនទាន់មានប្រតិបត្តិការទេ'), findsOneWidget);
  });

  testWidgets('history rows carry a category avatar; income shows +', (tester) async {
    await pumpWith(
      tester,
      const HistoryScreen(),
      overrides: [
        categoriesProvider.overrideWith((ref) async => cats),
        historyControllerProvider.overrideWith(() => FakeHistory([tx('a', 'food'), tx('b', 'salary', type: 'income')])),
      ],
    );
    expect(find.byType(CategoryAvatar), findsNWidgets(2));
    expect(find.text('+១២,០០០ ៛'), findsOneWidget);
    expect(find.byKey(const ValueKey('day-2026-12-20')), findsOneWidget);
  });

  testWidgets('the category picker is a grid of avatars for the right kind', (tester) async {
    await pumpWith(
      tester,
      const Scaffold(body: CategoryPicker(kind: 'expense')),
      overrides: [categoriesProvider.overrideWith((ref) async => cats)],
    );
    expect(find.byType(CategoryAvatar), findsNWidgets(2));
    expect(find.byKey(const ValueKey('category-food')), findsOneWidget);
    expect(find.text('ប្រាក់ខែ'), findsNothing);
  });
}
