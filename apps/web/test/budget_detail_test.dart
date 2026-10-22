import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:monetae_web/api/budget_detail_controller.dart';
import 'package:monetae_web/data/api_dtos.dart';
import 'package:monetae_web/data/mock_budgets_goals.dart';
import 'package:monetae_web/l10n/app_localizations_en.dart';
import 'package:monetae_web/pages/app_shell.dart';
import 'package:monetae_web/pages/budget_detail_page.dart';
import 'package:monetae_web/pages/home_page.dart';
import 'package:monetae_web/pages/new_transaction_page.dart';
import 'package:monetae_web/widgets/budget_card.dart';
import 'package:monetae_web/widgets/budget_progress.dart';
import 'package:monetae_web/widgets/category_pie_chart.dart';
import 'package:monetae_web/widgets/transaction_card.dart';

import 'api_session_test.dart' as api;
import 'components_test.dart' as harness;
import 'edit_transaction_test.dart' as edit;
import 'home_assembly_test.dart' as home;
import 'home_v2_test.dart' as mobile;

const secondCategory = '00000000-0000-4000-8000-000000000056';

class BudgetFixture extends edit.EditFixture {
  BudgetFixture() {
    base.categories.add(
      CategoryDto.fromJson({
        ...base.categories.first.toJson(),
        'id': secondCategory,
        'name': 'Movilidad',
        'icon': 'transport',
        'color': '#E6A355',
      }),
    );
  }
  BudgetDto budget = BudgetDto.fromJson({
    ...mockBudgets(home.l).first.toJson(),
    'start_on': '2026-09-01',
    'end_on': null,
    'amount': '100.00',
    'spent_amount': '88.50',
    'remaining_amount': '11.50',
    'report_total': {
      'report_currency': 'PEN',
      'report_amount': '88.50',
      'unconverted_count': 1,
      'by_currency': [
        {'currency': 'PEN', 'amount': '35.00'},
        {'currency': 'USD', 'amount': '8.00'},
      ],
    },
  });
  bool empty = false, budgetPagination = false, repeatedCursor = false;
  bool includeLoan = false;
  int budgetStatus = 200;
  int? pageStatus;
  Completer<http.Response>? pendingBudget;
  Completer<http.Response>? pendingPage;
  int gets = 0;
  final queries = <Uri>[];
  List<Map<String, Object?>> get rows => empty
      ? []
      : [
          {...record, 'amount': '-10.00'},
          {
            ...record,
            'id': '00000000-0000-4000-8000-000000000102',
            'title': 'Otra compra',
            'amount': '-5.00',
          },
          {
            ...record,
            'id': '00000000-0000-4000-8000-000000000103',
            'category_id': secondCategory,
            'title': 'Pasaje',
            'amount': '-20.00',
          },
          {
            ...record,
            'id': '00000000-0000-4000-8000-000000000104',
            'title': 'Compra en dólares',
            'amount': '-8.00',
            'currency': 'USD',
          },
          if (includeLoan)
            {
              ...record,
              'id': '00000000-0000-4000-8000-000000000105',
              'title': 'Pago de préstamo',
              'amount': '-110.00',
              'kind': 'loan',
              'category_id': null,
              'loan_id': '00000000-0000-4000-8000-000000000106',
            },
        ];
  @override
  Future<http.Response> handle(http.Request r) async {
    final path = r.url.path;
    if (path == '/api/v1/budgets/${budget.id}') {
      requests.add(r);
      gets++;
      if (pendingBudget != null) return pendingBudget!.future;
      return budgetStatus == 200
          ? api.ok(budget.toJson())
          : api.problem(budgetStatus);
    }
    if (path == '/api/v1/budgets') {
      requests.add(r);
      return api.ok({
        'items': [budget.toJson()],
        'next_cursor': null,
      });
    }
    if (path == '/api/v1/transactions' &&
        r.url.queryParameters.containsKey('budget_id')) {
      requests.add(r);
      queries.add(r.url);
      final next = r.url.queryParameters['cursor'] != null;
      if (next && pendingPage != null) {
        final response = pendingPage!;
        pendingPage = null;
        return response.future;
      }
      if (next && pageStatus != null) return api.problem(pageStatus!);
      return api.ok({
        'items': budgetPagination
            ? (next ? rows.skip(2) : rows.take(2)).toList()
            : rows,
        'next_cursor': budgetPagination && (!next || repeatedCursor)
            ? 'budget-next'
            : null,
      });
    }
    return super.handle(r);
  }
}

Future<void> mountDetail(
  WidgetTester tester,
  BudgetFixture f, {
  Brightness brightness = Brightness.light,
  bool tall = false,
}) async {
  Widget page() => BudgetDetailPage(
    session: f.session,
    budgetId: f.budget.id,
    today: home.today,
    animate: false,
  );
  await mobile.mountMobile(tester, brightness, (_, _) => page());
  if (tall) {
    tester.view.physicalSize = const Size(400, 1260);
    await tester.pumpAndSettle();
  }
}

void main() {
  harness.loadGoldenFonts();
  test('English labels and pluralization', () {
    final l = AppLocalizationsEn();
    expect(l.budgetDetailTitle, 'Budget details');
    expect(l.budgetDetailEmpty, 'No transactions in this period.');
    expect(l.budgetDetailForeignCount(1), '1 transaction in another currency');
    expect(l.budgetDetailForeignCount(2), '2 transactions in another currency');
  });
  // Literal examples of domain/budgets.py, including anchored/clamped months.
  for (final (period, start, end, today, first, last) in [
    ('daily', '2026-10-01', null, '2026-10-09', '2026-10-09', '2026-10-09'),
    ('weekly', '2026-12-31', null, '2027-01-08', '2027-01-07', '2027-01-13'),
    ('monthly', '2026-01-31', null, '2026-02-15', '2026-01-31', '2026-02-27'),
    ('monthly', '2026-01-31', null, '2026-02-28', '2026-02-28', '2026-03-30'),
    ('monthly', '2028-01-31', null, '2028-02-29', '2028-02-29', '2028-03-30'),
    ('monthly', '2026-01-31', null, '2026-03-31', '2026-03-31', '2026-04-29'),
    (
      'monthly',
      '2026-01-31',
      '2026-02-15',
      '2026-10-09',
      '2026-01-31',
      '2026-02-15',
    ),
    (
      'weekly',
      '2026-10-01',
      '2026-10-10',
      '2026-10-09',
      '2026-10-08',
      '2026-10-10',
    ),
    ('monthly', '2026-12-31', null, '2026-10-09', '2026-12-31', '2027-01-30'),
    (
      'custom',
      '2026-09-20',
      '2026-10-20',
      '2026-10-09',
      '2026-09-20',
      '2026-10-20',
    ),
  ]) {
    test('cycle $period $start $end at $today', () {
      final budget = BudgetDto.fromJson({
        ...mockBudgets(home.l).first.toJson(),
        'period': period,
        'start_on': start,
        'end_on': end,
      });
      final range = BudgetDetailPeriod.current(budget, DateTime.parse(today));
      expect(range.start, DateTime.parse('${first}T00:00:00Z'));
      expect(range.end, DateTime.parse('${last}T00:00:00Z'));
      expect(range.dateFrom, '${first}T05:00:00Z');
      final exclusiveEnd = DateTime.parse(last).add(const Duration(days: 1));
      expect(
        range.dateTo,
        '${exclusiveEnd.toIso8601String().substring(0, 10)}T05:00:00Z',
      );
    });
  }
  for (final fromHome in [true, false]) {
    testWidgets(
      'opens from ${fromHome ? 'Home' : 'Budgets tab'} with D12 range',
      (tester) async {
        final f = BudgetFixture();
        addTearDown(f.close);
        await mobile.mountMobile(
          tester,
          Brightness.light,
          (_, _) => fromHome
              ? HomePage(session: f.session, today: home.today, animate: false)
              : AppShell(session: f.session, today: home.today),
        );
        if (!fromHome) {
          await tester.tap(find.text(home.l.budgets).last);
          await tester.pumpAndSettle();
        }
        final card = find.byType(BudgetCard).first;
        await tester.ensureVisible(card);
        await tester.tap(
          find.descendant(of: card, matching: find.text(f.budget.name)),
        );
        await tester.pumpAndSettle();
        expect(find.byType(BudgetDetailPage), findsOneWidget);
        expect(find.text('Detalle de presupuesto'), findsOneWidget);
        expect(f.gets, 1);
        expect(
          f.queries.single.queryParameters,
          containsPair('budget_id', f.budget.id),
        );
        expect(
          f.queries.single.queryParameters,
          containsPair('date_from', '2026-10-01T05:00:00Z'),
        );
        expect(
          f.queries.single.queryParameters,
          containsPair('date_to', '2026-11-01T05:00:00Z'),
        );
        expect(
          f.queries.single.queryParameters.containsKey('category_id'),
          isFalse,
        );
      },
    );
  }
  testWidgets('history icon stays outside current-period navigation', (
    tester,
  ) async {
    final f = BudgetFixture();
    addTearDown(f.close);
    await mobile.mountMobile(
      tester,
      Brightness.light,
      (_, _) => HomePage(session: f.session, today: home.today, animate: false),
    );
    await tester.ensureVisible(find.byIcon(Icons.history));
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.byType(BudgetDetailPage), findsNothing);
    expect(f.gets, 0);
  });
  testWidgets(
    'whole-period pie groups without mixing currencies; list stays paginated',
    (tester) async {
      final f = BudgetFixture()..budgetPagination = true;
      addTearDown(f.close);
      await mountDetail(tester, f, tall: true);
      final pie = tester.widget<CategoryPieChart>(
        find.byType(CategoryPieChart),
      );
      expect(pie.slices.map((s) => s.amountLabel), ['20 S/.', '15 S/.']);
      expect(pie.slices.first.id, secondCategory);
      expect(pie.slices.first.weight, closeTo(20 / 35, .00001));
      expect(find.text('1 transacción en otra moneda'), findsOneWidget);
      expect(find.text(home.l.unconvertedNotice), findsOneWidget);
      expect(find.text('Gastado: 88,50 S/. / 100 S/.'), findsOneWidget);
      expect(
        tester
            .widget<BudgetProgress>(find.byType(BudgetProgress))
            .progress
            .fraction,
        .885,
      );
      expect(find.byType(TransactionCard), findsNWidgets(2));
      expect(f.queries, hasLength(2));
      await tester.ensureVisible(find.byKey(const Key('budget-load-more')));
      await tester.tap(find.byKey(const Key('budget-load-more')));
      await tester.pumpAndSettle();
      expect(f.queries, hasLength(3));
      expect(f.queries.last.queryParameters['cursor'], 'budget-next');
      expect(
        f.queries.every(
          (q) =>
              q.queryParameters['budget_id'] == f.budget.id &&
              q.queryParameters['date_from'] == '2026-10-01T05:00:00Z' &&
              q.queryParameters['date_to'] == '2026-11-01T05:00:00Z',
        ),
        isTrue,
      );
      expect(find.text(r'8 $'), findsOneWidget);
      expect(find.byType(TransactionCard), findsNWidgets(4));
      expect(find.byKey(const Key('budget-load-more')), findsNothing);
    },
  );
  testWidgets('budget error retries and empty period is visible', (
    tester,
  ) async {
    final f = BudgetFixture()..budgetStatus = 503;
    addTearDown(f.close);
    await mountDetail(tester, f);
    expect(find.text(home.l.connectionError), findsOneWidget);
    f.budgetStatus = 200;
    f.empty = true;
    await tester.tap(find.text(home.l.retry));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(home.l.budgetDetailEmpty),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text(home.l.budgetDetailEmpty), findsOneWidget);
    expect(
      tester.widget<CategoryPieChart>(find.byType(CategoryPieChart)).slices,
      isEmpty,
    );
  });
  testWidgets('later-page failure retries same cursor without duplicate rows', (
    tester,
  ) async {
    final f = BudgetFixture()..budgetPagination = true;
    addTearDown(f.close);
    await mountDetail(tester, f, tall: true);
    f.pageStatus = 503;
    await tester.ensureVisible(find.byKey(const Key('budget-load-more')));
    await tester.tap(find.byKey(const Key('budget-load-more')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(home.l.retry));
    expect(find.byKey(const Key('budget-page-error')), findsOneWidget);
    f.pageStatus = null;
    await tester.tap(find.text(home.l.retry));
    await tester.pumpAndSettle();
    expect(f.queries.last.queryParameters['cursor'], 'budget-next');
    expect(find.byType(TransactionCard), findsNWidgets(4));
    expect(find.byKey(const Key('budget-page-error')), findsNothing);
  });
  testWidgets(
    'return from saved edit refreshes report, pie and filtered feed',
    (tester) async {
      final f = BudgetFixture();
      addTearDown(f.close);
      await mountDetail(tester, f, tall: true);
      await tester.ensureVisible(find.byType(TransactionCard).first);
      await tester.tap(find.byType(TransactionCard).first);
      await tester.pumpAndSettle();
      expect(find.byType(NewTransactionPage), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('transaction-title')));
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('transaction-title')),
          matching: find.byType(TextField),
        ),
        'Compra editada',
      );
      await tester.tap(find.byKey(const Key('save-transaction')));
      await tester.pumpAndSettle();
      expect(f.patches, hasLength(1));
      expect(f.session.transactionRevision, 1);
      expect(f.gets, 2);
      expect(f.queries, hasLength(2));
      expect(find.byType(NewTransactionPage), findsNothing);
      await tester.ensureVisible(find.byType(TransactionCard).first);
      expect(find.text('Compra editada'), findsOneWidget);
    },
  );
  testWidgets(
    'loading resolves and the default clock uses Lima near UTC midnight',
    (tester) async {
      final f = BudgetFixture()..pendingBudget = Completer<http.Response>();
      addTearDown(f.close);
      await harness.mount(
        tester,
        Brightness.light,
        (_, _) => BudgetDetailPage(
          session: f.session,
          budgetId: f.budget.id,
          animate: false,
        ),
        now: () => DateTime.utc(2026, 11, 1, 4, 59),
        reducedMotion: true,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      f.pendingBudget!.complete(api.ok(f.budget.toJson()));
      await tester.pumpAndSettle();
      expect(
        f.queries.single.queryParameters['date_from'],
        '2026-10-01T05:00:00Z',
      );
      expect(
        f.queries.single.queryParameters['date_to'],
        '2026-11-01T05:00:00Z',
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );
  testWidgets(
    'USD budget report remains authoritative and PEN originals stay outside its pie',
    (tester) async {
      final f = BudgetFixture();
      addTearDown(f.close);
      f.budget = BudgetDto.fromJson({
        ...f.budget.toJson(),
        'currency': 'USD',
        'report_total': {
          ...f.budget.reportTotal.toJson(),
          'report_currency': 'USD',
        },
      });
      await mountDetail(tester, f, tall: true);
      final pie = tester.widget<CategoryPieChart>(
        find.byType(CategoryPieChart),
      );
      expect(pie.slices.single.amountLabel, r'8 $');
      expect(find.text('Gastado: 88,50 \$ / 100 \$'), findsOneWidget);
      expect(find.text('3 transacciones en otra moneda'), findsOneWidget);
      expect(find.text('10 S/.'), findsOneWidget);
    },
  );
  testWidgets('exceeded budget preserves the signed server remainder', (
    tester,
  ) async {
    final f = BudgetFixture();
    addTearDown(f.close);
    f.budget = BudgetDto.fromJson({
      ...f.budget.toJson(),
      'spent_amount': '120.00',
      'remaining_amount': '-20.00',
      'report_total': {
        ...f.budget.reportTotal.toJson(),
        'report_amount': '120.00',
      },
    });
    await mountDetail(tester, f);
    expect(find.text('20 S/. excedido de 100 S/.'), findsOneWidget);
    expect(find.text('120%'), findsOneWidget);
    expect(find.text('Gastado: 120 S/. / 100 S/.'), findsOneWidget);
  });
  testWidgets('refresh discards a late pagination error', (tester) async {
    final f = BudgetFixture()..budgetPagination = true;
    addTearDown(f.close);
    await mountDetail(tester, f, tall: true);
    final pending = Completer<http.Response>();
    f.pendingPage = pending;
    await tester.ensureVisible(find.byKey(const Key('budget-load-more')));
    await tester.tap(find.byKey(const Key('budget-load-more')));
    await tester.pump();
    await tester.tap(find.byTooltip(home.l.refresh));
    await tester.pumpAndSettle();
    pending.complete(api.problem(503));
    await tester.pumpAndSettle();
    expect(f.gets, 2);
    expect(find.byKey(const Key('budget-page-error')), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
  testWidgets(
    'loan capital is excluded from the pie and originals remain visible',
    (tester) async {
      final f = BudgetFixture()..includeLoan = true;
      addTearDown(f.close);
      await mountDetail(tester, f, tall: true);
      final pie = tester.widget<CategoryPieChart>(
        find.byType(CategoryPieChart),
      );
      expect(pie.slices.map((slice) => slice.amountLabel), [
        '20 S/.',
        '15 S/.',
      ]);
      expect(find.text(home.l.budgetDetailLoansNotice), findsOneWidget);
      expect(find.text('Gastado: 88,50 S/. / 100 S/.'), findsOneWidget);
      await tester.ensureVisible(find.byType(TransactionCard).last);
      expect(find.text('110 S/.'), findsOneWidget);
    },
  );
  test('chart guards repeated cursors', () async {
    final f = BudgetFixture()
      ..budgetPagination = true
      ..repeatedCursor = true;
    addTearDown(f.close);
    final c = BudgetDetailController(f.api, id: f.budget.id, today: home.today);
    addTearDown(c.dispose);
    await c.detail.load();
    expect(c.detail.error, isNotNull);
    expect(f.queries, hasLength(2));
  });
  for (final brightness in Brightness.values) {
    for (final empty in [false, true]) {
      testWidgets(
        'golden ${empty ? 'empty' : 'data'} budget detail ${brightness.name}',
        (tester) async {
          final f = BudgetFixture()..empty = empty;
          if (empty) {
            f.budget = BudgetDto.fromJson({
              ...f.budget.toJson(),
              'spent_amount': '0.00',
              'remaining_amount': '100.00',
              'report_total': {
                'by_currency': <Object?>[],
                'report_currency': 'PEN',
                'report_amount': '0.00',
                'unconverted_count': 0,
              },
            });
          }
          addTearDown(f.close);
          await mountDetail(tester, f, brightness: brightness, tall: !empty);
          expect(tester.takeException(), isNull);
          await expectLater(
            find.byKey(const Key('capture')),
            matchesGoldenFile(
              'goldens/budget_detail_${empty ? 'empty' : 'data'}_${brightness.name}.png',
            ),
          );
        },
      );
    }
  }
}
