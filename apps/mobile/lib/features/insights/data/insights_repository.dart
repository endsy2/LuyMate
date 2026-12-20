import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

Map<Currency, Money> perCurrency(Map<String, dynamic> m) => {
  for (final c in Currency.values) c: Money((m[c.code] as num? ?? 0).toInt(), c),
};

class CategoryTotal {
  const CategoryTotal({required this.categoryKey, required this.nameKm, required this.nameEn, required this.total});
  final String categoryKey;
  final String nameKm;
  final String nameEn;
  final Money total;
}

class MonthlySummary {
  const MonthlySummary({required this.month, required this.expense, required this.income, required this.byCategory});
  factory MonthlySummary.fromJson(Map<String, dynamic> j) => MonthlySummary(
    month: j['month'] as String,
    expense: perCurrency(j['expense'] as Map<String, dynamic>),
    income: perCurrency(j['income'] as Map<String, dynamic>),
    byCategory: [
      for (final r in j['byCategory'] as List)
        CategoryTotal(
          categoryKey: r['categoryKey'] as String,
          nameKm: r['nameKm'] as String,
          nameEn: r['nameEn'] as String,
          total: Money(r['totalMinor'] as int, Currency.fromCode(r['currency'] as String)),
        ),
    ],
  );
  final String month;
  final Map<Currency, Money> expense;
  final Map<Currency, Money> income;
  final List<CategoryTotal> byCategory;

  /// Rows for one currency's chart; currencies are never combined.
  List<CategoryTotal> categoriesIn(Currency c) => [
    for (final r in byCategory)
      if (r.total.currency == c) r,
  ];
}

class Comparison {
  const Comparison({required this.current, required this.previous, required this.difference});
  factory Comparison.fromJson(Map<String, dynamic> j) => Comparison(
    current: perCurrency((j['current'] as Map<String, dynamic>)['expense'] as Map<String, dynamic>),
    previous: perCurrency((j['comparison'] as Map<String, dynamic>)['expense'] as Map<String, dynamic>),
    difference: perCurrency((j['difference'] as Map<String, dynamic>)['expense'] as Map<String, dynamic>),
  );
  final Map<Currency, Money> current;
  final Map<Currency, Money> previous;

  /// Computed by the server, per currency (may be negative).
  final Map<Currency, Money> difference;
}

class InsightsRepository {
  InsightsRepository(this._dio);
  final Dio _dio;

  Future<MonthlySummary> monthly({String? month}) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/v1/analytics/monthly', queryParameters: {'month': ?month});
    return MonthlySummary.fromJson(res.data!);
  });

  Future<Comparison> compareMonths() => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/v1/analytics/compare');
    return Comparison.fromJson(res.data!);
  });
}

final insightsRepositoryProvider = Provider<InsightsRepository>((ref) => InsightsRepository(ref.watch(dioProvider)));
final monthlySummaryProvider = FutureProvider.family<MonthlySummary, String?>(
  (ref, month) => ref.watch(insightsRepositoryProvider).monthly(month: month),
);
final comparisonProvider = FutureProvider<Comparison>((ref) => ref.watch(insightsRepositoryProvider).compareMonths());
