import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../offline/offline_cache.dart';

/// A day's totals from GET /api/v1/analytics/daily. Each currency stays separate.
class DailySummary {
  const DailySummary({required this.date, required this.expense, required this.income, required this.count});

  factory DailySummary.fromJson(Map<String, dynamic> json) {
    Map<Currency, Money> perCurrency(Map<String, dynamic> m) => {
      for (final c in Currency.values) c: Money((m[c.code] as num? ?? 0).toInt(), c),
    };
    return DailySummary(
      date: json['date'] as String,
      expense: perCurrency(json['expense'] as Map<String, dynamic>),
      income: perCurrency(json['income'] as Map<String, dynamic>),
      count: json['count'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
    'date': date,
    'expense': {for (final e in expense.entries) e.key.code: e.value.minor},
    'income': {for (final e in income.entries) e.key.code: e.value.minor},
    'count': count,
  };

  /// Zero totals, used when nothing can be loaded.
  factory DailySummary.empty() => DailySummary(
    date: '',
    expense: {for (final c in Currency.values) c: Money(0, c)},
    income: {for (final c in Currency.values) c: Money(0, c)},
    count: 0,
  );

  final String date;
  final Map<Currency, Money> expense;
  final Map<Currency, Money> income;
  final int count;
}

class AnalyticsRepository {
  AnalyticsRepository(this._dio);
  final Dio _dio;

  Future<DailySummary> daily({String? date}) => guardApi(() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/v1/analytics/daily', queryParameters: {'date': ?date});
    return DailySummary.fromJson(res.data!);
  });
}

final analyticsRepositoryProvider = Provider<AnalyticsRepository>((ref) => AnalyticsRepository(ref.watch(dioProvider)));

/// Today's totals. Invalidate after any saved transaction so home refreshes without a restart.
final dailySummaryProvider = FutureProvider<DailySummary>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return cachedLoad(
    load: ref.watch(analyticsRepositoryProvider).daily,
    save: (d) => db.putDoc('daily', d.toJson()),
    cached: () async {
      final j = await db.doc('daily');
      if (j == null) return null;
      final cachedDay = DailySummary.fromJson(j);
      // Yesterday's copy is not "today": show zeros for a new day instead.
      final today = DateTime.now().toUtc().add(const Duration(hours: 7)).toIso8601String().substring(0, 10);
      return cachedDay.date == today ? cachedDay : DailySummary.empty();
    },
  );
});
