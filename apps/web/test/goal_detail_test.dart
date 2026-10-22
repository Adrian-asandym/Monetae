import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:monetae_web/api/goal_detail_controller.dart';
import 'package:monetae_web/data/api_dtos.dart';
import 'package:monetae_web/data/mock_budgets_goals.dart';
import 'package:monetae_web/l10n/app_localizations_en.dart';
import 'package:monetae_web/pages/goal_detail_page.dart';
import 'package:monetae_web/pages/home_page.dart';
import 'package:monetae_web/pages/new_transaction_page.dart';
import 'package:monetae_web/widgets/goal_card.dart';
import 'package:monetae_web/widgets/transaction_card.dart';

import 'api_session_test.dart' as api;
import 'components_test.dart' as harness;
import 'edit_transaction_test.dart' as edit;
import 'home_assembly_test.dart' as home;
import 'home_v2_test.dart' as mobile;

class GoalFixture extends edit.EditFixture {
  GoalDto goal = GoalDto.fromJson({
    ...mockGoals(home.l).first.toJson(),
    'target_amount': '100.00',
    'progress_amount': '40.00',
    'due_on': '2026-10-31',
    'report_total': {
      'report_currency': 'PEN',
      'report_amount': '70.40',
      'unconverted_count': 1,
      'by_currency': [
        {'currency': 'PEN', 'amount': '40.00'},
        {'currency': 'USD', 'amount': '8.00'},
      ],
    },
  });
  bool empty = false, goalPagination = false, overlap = false;
  bool repeatedCursor = false, includeLoan = false;
  int goalStatus = 200, feedStatus = 200;
  int? pageStatus;
  Completer<http.Response>? pendingGoal, pendingPage;
  int gets = 0, goalLists = 0;
  final queries = <Uri>[];
  List<Map<String, Object?>> get rows => empty
      ? []
      : [
          {...record, 'amount': '-10.00'},
          {
            ...record,
            'id': '00000000-0000-4000-8000-000000000102',
            'title': 'Otro aporte',
            'amount': '5.00',
            'kind': 'income',
          },
          {
            ...record,
            'id': '00000000-0000-4000-8000-000000000103',
            'title': 'Aporte en dólares',
            'amount': '8.00',
            'currency': 'USD',
            'kind': 'income',
          },
          if (includeLoan)
            {
              ...record,
              'id': '00000000-0000-4000-8000-000000000104',
              'title': 'Pago de préstamo',
              'amount': '-110.00',
              'kind': 'loan',
              'category_id': null,
              'loan_id': '00000000-0000-4000-8000-000000000105',
            },
        ];

  @override
  Future<http.Response> handle(http.Request r) async {
    final path = r.url.path;
    if (path == '/api/v1/goals/${goal.id}') {
      requests.add(r);
      gets++;
      if (pendingGoal != null) return pendingGoal!.future;
      return goalStatus == 200
          ? api.ok(goal.toJson())
          : api.problem(goalStatus);
    }
    if (path == '/api/v1/goals') {
      requests.add(r);
      goalLists++;
      return api.ok({
        'items': [goal.toJson()],
        'next_cursor': null,
      });
    }
    if (path == '/api/v1/transactions' &&
        r.url.queryParameters.containsKey('goal_id')) {
      requests.add(r);
      queries.add(r.url);
      final next = r.url.queryParameters['cursor'] != null;
      if (next && pendingPage != null) {
        final pending = pendingPage!;
        pendingPage = null;
        return pending.future;
      }
      final status = next ? pageStatus ?? feedStatus : feedStatus;
      if (status != 200) return api.problem(status);
      return api.ok({
        'items': goalPagination
            ? (next ? rows.skip(overlap ? 1 : 2) : rows.take(2)).toList()
            : rows,
        'next_cursor': goalPagination && (!next || repeatedCursor)
            ? 'goal-next'
            : null,
      });
    }
    return super.handle(r);
  }
}

Future<void> mountDetail(
  WidgetTester tester,
  GoalFixture f, {
  Brightness brightness = Brightness.light,
  bool tall = false,
}) async {
  await mobile.mountMobile(
    tester,
    brightness,
    (_, _) => GoalDetailPage(
      session: f.session,
      goalId: f.goal.id,
      today: home.today,
    ),
  );
  if (tall) {
    tester.view.physicalSize = const Size(400, 1100);
    await tester.pumpAndSettle();
  }
}

String headerAmount(WidgetTester tester) => tester
    .widget<Text>(find.byKey(const Key('goal-detail-amounts')))
    .textSpan!
    .toPlainText();

Future<void> more(WidgetTester tester) async {
  final button = find.byKey(const Key('goal-load-more'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  harness.loadGoldenFonts();
  test('English detail labels', () {
    final l = AppLocalizationsEn();
    expect(l.goalDetailTitle, 'Goal details');
    expect(l.goalDetailEmpty, 'No transactions in this goal.');
    expect(l.goalDetailSaved, 'Saved');
    expect(l.goalDetailSpent, 'Spent');
  });

  testWidgets('Home goal opens detail and returning reloads the goal cards', (
    tester,
  ) async {
    final f = GoalFixture();
    addTearDown(f.close);
    await mobile.mountMobile(
      tester,
      Brightness.light,
      (_, _) => HomePage(session: f.session, today: home.today, animate: false),
    );
    final initialLists = f.goalLists;
    final card = find.byType(GoalCard).first;
    await tester.ensureVisible(card);
    await tester.tap(
      find.descendant(of: card, matching: find.text(f.goal.name)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GoalDetailPage), findsOneWidget);
    expect(find.text(home.l.goalDetailTitle), findsOneWidget);
    expect(f.gets, 1);
    expect(f.queries.single.queryParameters, {
      'limit': '50',
      'goal_id': f.goal.id,
    });
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(f.goalLists, initialLists + 1);
    expect(find.byType(GoalDetailPage), findsNothing);
  });

  testWidgets('feed is lazy, paginated by goal only and deduplicates rows', (
    tester,
  ) async {
    final f = GoalFixture()
      ..goalPagination = true
      ..overlap = true;
    addTearDown(f.close);
    await mountDetail(tester, f, tall: true);
    expect(f.queries, hasLength(1));
    expect(find.byType(TransactionCard), findsNWidgets(2));
    await more(tester);
    expect(f.queries, hasLength(2));
    expect(f.queries.last.queryParameters, {
      'limit': '50',
      'cursor': 'goal-next',
      'goal_id': f.goal.id,
    });
    expect(find.byType(TransactionCard), findsNWidgets(3));
    expect(find.byKey(const Key('goal-load-more')), findsNothing);
    expect(headerAmount(tester), '40 S/. / 100 S/.');
    expect(
      f.requests.where((r) => r.url.path.startsWith('/api/v1/reports/goals')),
      isEmpty,
    );
  });

  for (final failFeed in [false, true]) {
    testWidgets(
      'initial ${failFeed ? 'feed' : 'goal'} error retries to empty',
      (tester) async {
        final f = GoalFixture();
        if (failFeed) {
          f.feedStatus = 503;
        } else {
          f.goalStatus = 503;
        }
        addTearDown(f.close);
        await mountDetail(tester, f);
        expect(find.text(home.l.connectionError), findsOneWidget);
        f.goalStatus = f.feedStatus = 200;
        f.empty = true;
        await tester.tap(find.text(home.l.retry));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(home.l.goalDetailEmpty));
        expect(find.text(home.l.goalDetailEmpty), findsOneWidget);
        expect(find.byType(TransactionCard), findsNothing);
      },
    );
  }

  testWidgets('later-page error retries the same cursor and keeps progress', (
    tester,
  ) async {
    final f = GoalFixture()
      ..goalPagination = true
      ..pageStatus = 503;
    addTearDown(f.close);
    await mountDetail(tester, f, tall: true);
    await more(tester);
    expect(find.byKey(const Key('goal-page-error')), findsOneWidget);
    expect(find.byType(TransactionCard), findsNWidgets(2));
    expect(headerAmount(tester), '40 S/. / 100 S/.');
    f.pageStatus = null;
    await tester.ensureVisible(find.text(home.l.retry));
    await tester.tap(find.text(home.l.retry));
    await tester.pumpAndSettle();
    expect(f.queries.map((q) => q.queryParameters['cursor']), [
      null,
      'goal-next',
      'goal-next',
    ]);
    expect(find.byType(TransactionCard), findsNWidgets(3));
    expect(find.byKey(const Key('goal-page-error')), findsNothing);
  });

  testWidgets(
    'return from saved edit refreshes server progress and goal feed',
    (tester) async {
      final f = GoalFixture();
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
        'Aporte editado',
      );
      f.goal = GoalDto.fromJson({
        ...f.goal.toJson(),
        'progress_amount': '55.00',
      });
      await tester.tap(find.byKey(const Key('save-transaction')));
      await tester.pumpAndSettle();
      expect(f.patches, hasLength(1));
      expect(f.gets, 2);
      expect(f.queries, hasLength(2));
      expect(f.session.transactionRevision, 1);
      expect(find.byType(NewTransactionPage), findsNothing);
      expect(headerAmount(tester), '55 S/. / 100 S/.');
      expect(find.text('55%'), findsOneWidget);
      await tester.ensureVisible(find.text('Aporte editado'));
      expect(find.text('Aporte editado'), findsOneWidget);
    },
  );

  testWidgets('return from cancelled edit also refreshes', (tester) async {
    final f = GoalFixture();
    addTearDown(f.close);
    await mountDetail(tester, f, tall: true);
    await tester.ensureVisible(find.byType(TransactionCard).first);
    await tester.tap(find.byType(TransactionCard).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(f.patches, isEmpty);
    expect(f.gets, 2);
    expect(f.queries, hasLength(2));
  });

  testWidgets('loading and default Lima clock before UTC midnight', (
    tester,
  ) async {
    final f = GoalFixture()..pendingGoal = Completer<http.Response>();
    addTearDown(f.close);
    f.goal = GoalDto.fromJson({...f.goal.toJson(), 'due_on': '2026-10-09'});
    await harness.mount(
      tester,
      Brightness.light,
      (_, _) => GoalDetailPage(session: f.session, goalId: f.goal.id),
      now: () => DateTime.utc(2026, 10, 10, 4, 59),
      reducedMotion: true,
    );
    expect(find.byKey(const Key('goal-detail-loading')), findsOneWidget);
    f.pendingGoal!.complete(api.ok(f.goal.toJson()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('goal-detail-loading')), findsNothing);
    expect(find.text('60 S/./día para 1 día'), findsOneWidget);
  });

  testWidgets(
    'foreign originals, server converted total and loan capital stay separate',
    (tester) async {
      final f = GoalFixture()..includeLoan = true;
      addTearDown(f.close);
      await mountDetail(tester, f, tall: true);
      expect(headerAmount(tester), '40 S/. / 100 S/.');
      expect(find.text('40%'), findsOneWidget);
      expect(find.text(home.l.convertedTotal('70,40 S/.')), findsOneWidget);
      expect(find.text('40 S/. · 8 \$'), findsOneWidget);
      expect(find.text(home.l.unconvertedNotice), findsOneWidget);
      await tester.ensureVisible(find.byType(TransactionCard).last);
      expect(find.text('110 S/.'), findsOneWidget);
      expect(find.text('8 \$'), findsOneWidget);
      expect(f.gets, 1);
    },
  );

  testWidgets(
    'dates retain creation without a deadline and include other years',
    (tester) async {
      final f = GoalFixture();
      addTearDown(f.close);
      f.goal = GoalDto.fromJson({
        ...f.goal.toJson(),
        'created_at': '2025-12-31T04:59:00Z',
        'due_on': null,
      });
      await mountDetail(tester, f);
      expect(find.text('30 de diciembre, 2025'), findsOneWidget);
      expect(find.text(home.l.goalNoDueDate), findsOneWidget);
      f.goal = GoalDto.fromJson({...f.goal.toJson(), 'due_on': '2027-01-01'});
      await tester.tap(find.byTooltip(home.l.refresh));
      await tester.pumpAndSettle();
      expect(
        find.text('30 de diciembre, 2025 – 1 de enero, 2027'),
        findsOneWidget,
      );
      expect(find.text(home.l.goalNoDueDate), findsNothing);
    },
  );

  testWidgets('large exact amounts fit the circle and long names can wrap', (
    tester,
  ) async {
    final f = GoalFixture();
    addTearDown(f.close);
    f.goal = GoalDto.fromJson({
      ...f.goal.toJson(),
      'name': 'Fondo de ahorro para un objetivo de nombre muy largo',
      'progress_amount': '1234567890123456.78',
      'target_amount': '9999999999999999.99',
    });
    await mountDetail(tester, f);
    expect(tester.takeException(), isNull);
    expect(headerAmount(tester), contains('1.234.567.890.123.456,78'));
    expect(find.text('12%'), findsOneWidget);
  });

  for (final (amount, percent, fill) in [
    ('120.00', '120%', 1.0),
    ('-20.00', '0%', 0.0),
  ]) {
    testWidgets('server amount $amount stays signed; geometry is bounded', (
      tester,
    ) async {
      final f = GoalFixture();
      addTearDown(f.close);
      f.goal = GoalDto.fromJson({
        ...f.goal.toJson(),
        'progress_amount': amount,
      });
      await mountDetail(tester, f);
      expect(find.text(percent), findsOneWidget);
      expect(
        headerAmount(tester),
        '${amount == '120.00' ? '120' : '-20'} S/. / 100 S/.',
      );
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byKey(const Key('goal-detail-progress')),
            )
            .value,
        fill,
      );
      if (fill == 1) expect(find.text(home.l.goalReached), findsOneWidget);
    });
  }

  testWidgets('refresh discards stale pagination error and resets the cursor', (
    tester,
  ) async {
    final f = GoalFixture()..goalPagination = true;
    addTearDown(f.close);
    await mountDetail(tester, f, tall: true);
    final pending = Completer<http.Response>();
    f.pendingPage = pending;
    final button = find.byKey(const Key('goal-load-more'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await tester.tap(find.byTooltip(home.l.refresh));
    await tester.pumpAndSettle();
    pending.complete(api.problem(503));
    await tester.pumpAndSettle();
    expect(f.gets, 2);
    expect(f.queries.last.queryParameters['cursor'], isNull);
    expect(find.byKey(const Key('goal-page-error')), findsNothing);
    expect(find.byKey(const Key('goal-load-more')), findsOneWidget);
    expect(find.byType(TransactionCard), findsNWidgets(2));
    await more(tester);
    expect(find.byType(TransactionCard), findsNWidgets(3));
  });

  testWidgets('repeated cursor cannot loop network requests', (tester) async {
    final f = GoalFixture()
      ..goalPagination = true
      ..repeatedCursor = true;
    addTearDown(f.close);
    await mountDetail(tester, f, tall: true);
    await more(tester);
    await more(tester);
    expect(find.byKey(const Key('goal-page-error')), findsOneWidget);
    expect(f.queries, hasLength(2));
  });

  test(
    'controller preserves not found errors instead of showing an empty goal',
    () async {
      final f = GoalFixture()..goalStatus = 404;
      addTearDown(f.close);
      final controller = GoalDetailController(f.api, id: f.goal.id);
      addTearDown(controller.dispose);
      await controller.detail.load();
      expect(controller.detail.error?.statusCode, 404);
      expect(controller.detail.data, isNull);
      expect(f.queries, isEmpty);
    },
  );

  for (final brightness in Brightness.values) {
    for (final spend in [false, true]) {
      testWidgets('golden ${spend ? 'spend' : 'save'} goal ${brightness.name}', (
        tester,
      ) async {
        final f = GoalFixture();
        addTearDown(f.close);
        if (spend) {
          f.goal = GoalDto.fromJson({
            ...f.goal.toJson(),
            'name': 'Equipo de trabajo',
            'kind': 'spend',
            'currency': 'USD',
            'color': '#59A849',
            'icon': 'work',
            'due_on': null,
            'report_total': {
              'by_currency': [
                {'currency': 'USD', 'amount': '40.00'},
              ],
              'report_currency': 'USD',
              'report_amount': '40.00',
              'unconverted_count': 0,
            },
          });
        }
        await mountDetail(tester, f, brightness: brightness, tall: true);
        expect(
          find.text(spend ? home.l.spendingGoal : home.l.savingsGoal),
          findsOneWidget,
        );
        expect(
          find.text(spend ? home.l.goalDetailSpent : home.l.goalDetailSaved),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byKey(const Key('capture')),
          matchesGoldenFile(
            'goldens/goal_detail_${spend ? 'spend' : 'save'}_${brightness.name}.png',
          ),
        );
      });
    }
    testWidgets('golden empty goal ${brightness.name}', (tester) async {
      final f = GoalFixture()..empty = true;
      addTearDown(f.close);
      f.goal = GoalDto.fromJson({
        ...f.goal.toJson(),
        'progress_amount': '0.00',
        'report_total': {
          'by_currency': <Object?>[],
          'report_currency': 'PEN',
          'report_amount': '0.00',
          'unconverted_count': 0,
        },
      });
      await mountDetail(tester, f, brightness: brightness);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const Key('capture')),
        matchesGoldenFile('goldens/goal_detail_empty_${brightness.name}.png'),
      );
    });
  }
}
