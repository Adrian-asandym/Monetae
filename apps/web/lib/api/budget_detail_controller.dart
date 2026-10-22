import 'package:decimal/decimal.dart';

import '../data/api_dtos.dart';
import 'api_client.dart';
import 'home_controller.dart';
import 'transaction_feed.dart';

/// Calendar dates for display and the matching half-open transaction query.
/// Mirrors domain/budgets.py's anchored cycles; amounts remain server-owned.
final class BudgetDetailPeriod {
  const BudgetDetailPeriod(this.start, this.end);
  final DateTime start;
  final DateTime end;

  factory BudgetDetailPeriod.current(BudgetDto budget, DateTime today) {
    // UTC here represents calendar dates, avoiding the device's DST arithmetic.
    DateTime calendar(String value) {
      final date = DateTime.parse(value);
      return DateTime.utc(date.year, date.month, date.day);
    }

    final start = calendar(budget.startOn);
    final end = budget.endOn == null ? null : calendar(budget.endOn!);
    if (budget.period == BudgetPeriod.custom) {
      return BudgetDetailPeriod(start, end!);
    }
    var target = DateTime.utc(today.year, today.month, today.day);
    if (end != null && target.isAfter(end)) target = end;
    if (target.isBefore(start)) target = start;
    late DateTime first;
    late DateTime last;
    if (budget.period == BudgetPeriod.monthly) {
      DateTime anchor(int offset) {
        final month = DateTime.utc(start.year, start.month + offset);
        final days = DateTime.utc(month.year, month.month + 1, 0).day;
        return DateTime.utc(month.year, month.month, start.day.clamp(1, days));
      }

      var offset = (target.year - start.year) * 12 + target.month - start.month;
      if (anchor(offset).isAfter(target)) offset--;
      first = anchor(offset);
      last = anchor(offset + 1).subtract(const Duration(days: 1));
    } else {
      final days = budget.period == BudgetPeriod.daily ? 1 : 7;
      first = start.add(
        Duration(days: target.difference(start).inDays ~/ days * days),
      );
      last = first.add(Duration(days: days - 1));
    }
    return BudgetDetailPeriod(
      first,
      end != null && end.isBefore(last) ? end : last,
    );
  }

  // TODO(timezone): generalize the UI's America/Lima convention to IANA zones,
  // as in category_detail_page.dart. Lima has no daylight saving changes.
  String _boundary(DateTime date) => DateTime.utc(
    date.year,
    date.month,
    date.day,
    5,
  ).toIso8601String().replaceFirst('.000Z', 'Z');
  String get dateFrom => _boundary(start);
  String get dateTo => _boundary(end.add(const Duration(days: 1)));
}

final class BudgetDetailData {
  const BudgetDetailData({
    required this.budget,
    required this.period,
    required this.feed,
    required this.chartFeed,
  });
  final BudgetDto budget;
  final BudgetDetailPeriod period;
  final TransactionFeed feed;
  final TransactionFeed chartFeed;

  /// Originals of other currencies stay outside the chart, never converted.
  int get foreignCount => chartFeed.transactions
      .where((item) => item.currency != budget.currency)
      .length;

  bool get hasLoanMovements =>
      chartFeed.transactions.any((item) => item.kind == TransactionKind.loan);

  HomeCategoryData get categories {
    final totals = <String?, Decimal>{};
    for (final item in chartFeed.transactions) {
      // A loan's original amount includes capital. The transaction DTO does not
      // expose the report's interest-only entry, so never chart its full amount.
      if (item.currency != budget.currency ||
          item.kind == TransactionKind.loan) {
        continue;
      }
      totals.update(
        item.categoryId,
        (value) => value + Decimal.parse(item.amount).abs(),
        ifAbsent: () => Decimal.parse(item.amount).abs(),
      );
    }
    return HomeCategoryData([
      for (final entry in totals.entries)
        CategoryReportRowDto(
          categoryId: entry.key,
          kind: CategoryReportRowKind.expense,
          startOn: period.start.toIso8601String().substring(0, 10),
          endOn: period.end.toIso8601String().substring(0, 10),
          total: ReportTotalDto(
            byCurrency: const [],
            reportCurrency: budget.currency,
            reportAmount: entry.value.toString(),
            unconvertedCount: 0,
          ),
        ),
    ], chartFeed.categories);
  }

  BudgetDto get header => BudgetDto.fromJson({
    ...budget.toJson(),
    'start_on': period.start.toIso8601String().substring(0, 10),
    'end_on': period.end.toIso8601String().substring(0, 10),
  });
}

final class BudgetDetailController {
  BudgetDetailController(this.api, {required this.id, required this.today}) {
    detail = HomeBlock(() async {
      // The current-cycle report is embedded in this response, as on Home.
      // TODO: /reports/budgets is declared in 0.8.0 but has no backend handler.
      final budget = await api.budget(id);
      final period = BudgetDetailPeriod.current(budget, today);
      TransactionFeed feed() => TransactionFeed(
        api,
        budgetId: id,
        dateFrom: period.dateFrom,
        dateTo: period.dateTo,
      );
      final list = feed();
      await list.load();
      // The chart covers the whole period, while the list keeps its own cursor.
      // Reuse the first page and catalogs rather than requesting them twice.
      final chart = feed()
        ..accounts.addAll(list.accounts)
        ..categories.addAll(list.categories)
        ..tags.addAll(list.tags)
        ..transactions.addAll(list.transactions)
        ..nextCursor = list.nextCursor;
      final seen = <String>{};
      while (chart.nextCursor != null) {
        if (!seen.add(chart.nextCursor!)) {
          throw const ApiException(ApiErrorKind.unavailable);
        }
        await chart.loadMore();
      }
      return BudgetDetailData(
        budget: budget,
        period: period,
        feed: list,
        chartFeed: chart,
      );
    });
  }
  final ApiClient api;
  final String id;
  final DateTime today;
  late final HomeBlock<BudgetDetailData> detail;
  void dispose() => detail.dispose();
}
