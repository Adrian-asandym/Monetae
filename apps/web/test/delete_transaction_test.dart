import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:monetae_web/data/api_dtos.dart';
import 'package:monetae_web/pages/home_page.dart';
import 'package:monetae_web/pages/new_transaction_page.dart';
import 'package:monetae_web/pages/transactions_page.dart';
import 'package:monetae_web/widgets/transaction_card.dart';

import 'api_session_test.dart' as fixtures;
import 'edit_transaction_test.dart' as edit;
import 'components_test.dart' as harness;

class DeleteFixture extends edit.EditFixture {
  DeleteFixture({super.changes}) {
    session.user = CurrentUserDto.fromJson({
      ...session.user!.toJson(),
      'preferences': {
        ...session.user!.preferences.toJson(),
        'transaction_card': {
          ...session.user!.preferences.transactionCard.toJson(),
          'show_actions': true,
        },
      },
    });
  }

  bool deleted = false;
  int deleteStatus = 200;
  int restoreStatus = 200;
  String code = 'synthetic_error';
  Completer<void>? deleteGate;
  List<http.Request> get deletes =>
      requests.where((r) => r.method == 'DELETE').toList();
  List<http.Request> get restores =>
      requests.where((r) => r.url.path.endsWith('/restore')).toList();

  http.Response failure(int status) => http.Response(
    jsonEncode({
      'type': 'about:blank',
      'title': 'Synthetic error',
      'detail': 'Synthetic server error',
      'status': status,
      'code': code,
    }),
    status,
    headers: {'content-type': 'application/problem+json'},
  );

  @override
  Future<http.Response> handle(http.Request r) async {
    if (r.method == 'DELETE') {
      requests.add(r);
      await deleteGate?.future;
      if (deleteStatus != 200) return failure(deleteStatus);
      deleted = true;
      return fixtures.ok({'success': true, 'affected_count': 1});
    }
    if (r.url.path.endsWith('/restore')) {
      requests.add(r);
      if (restoreStatus != 200) return failure(restoreStatus);
      deleted = false;
      return fixtures.ok(record);
    }
    if (r.url.path == '/api/v1/transactions') {
      requests.add(r);
      return fixtures.ok({
        'items': deleted ? <Map<String, Object?>>[] : [record],
        'next_cursor': null,
      });
    }
    return super.handle(r);
  }
}

Future<void> mountList(
  WidgetTester tester,
  DeleteFixture f, {
  bool home = false,
}) => edit.mountRoute(
  tester,
  f,
  home
      ? HomePage(session: f.session, onViewTransactions: () {}, animate: false)
      : TransactionsPage(
          session: f.session,
          onDemo: () {},
          categoryIds: const [edit.correctionOut],
        ),
);

Future<void> openDelete(WidgetTester tester) async {
  final button = find.byTooltip(fixtures.l.deleteTransaction).last;
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('confirm-delete-transaction')), findsOneWidget);
}

Future<void> confirmDelete(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('confirm-delete-transaction')));
  await tester.pumpAndSettle();
}

void main() {
  harness.loadGoldenFonts();
  for (final entry in ['editor', 'card', 'home']) {
    testWidgets('$entry DELETE refreshes and Undo restores then refreshes', (
      tester,
    ) async {
      final f = DeleteFixture();
      addTearDown(f.close);
      await mountList(tester, f, home: entry == 'home');
      if (entry == 'editor') {
        await tester.ensureVisible(find.byType(TransactionCard));
        await tester.tap(find.byType(TransactionCard));
        await tester.pumpAndSettle();
      }
      final initial = f.feeds.length;
      await openDelete(tester);
      expect(find.text('Compra sintética').last, findsOneWidget);
      await confirmDelete(tester);
      expect(
        f.deletes.single.url.path,
        '/api/v1/transactions/${f.record['id']}',
      );
      expect(f.deletes.single.headers['X-CSRF-Token'], 'synthetic.edit');
      expect(f.session.transactionRevision, 1);
      expect(f.feeds.length, greaterThan(initial));
      expect(find.byType(NewTransactionPage), findsNothing);
      expect(find.text('Transacción eliminada'), findsOneWidget);
      expect(find.text('Compra sintética'), findsNothing);
      final afterDelete = f.feeds.length;
      await tester.tap(find.text('Deshacer'));
      await tester.pumpAndSettle();
      expect(f.restores.single.method, 'POST');
      expect(
        f.restores.single.url.path,
        '/api/v1/transactions/${f.record['id']}/restore',
      );
      expect(f.restores.single.headers['X-CSRF-Token'], 'synthetic.edit');
      expect(f.session.transactionRevision, 2);
      expect(f.feeds.length, greaterThan(afterDelete));
      expect(find.text('Compra sintética'), findsOneWidget);
      if (entry != 'home') {
        expect(f.feeds.last.url.queryParametersAll['category_id'], [
          edit.correctionOut,
        ]);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('$entry cancelling does not DELETE or refresh', (tester) async {
      final f = DeleteFixture();
      addTearDown(f.close);
      await mountList(tester, f, home: entry == 'home');
      if (entry == 'editor') {
        await tester.ensureVisible(find.byType(TransactionCard));
        await tester.tap(find.byType(TransactionCard));
        await tester.pumpAndSettle();
      }
      final initial = f.feeds.length;
      await openDelete(tester);
      await tester.tap(find.byKey(const Key('cancel-delete-transaction')));
      await tester.pumpAndSettle();
      expect(f.deletes, isEmpty);
      expect(f.restores, isEmpty);
      expect(f.feeds.length, initial);
      expect(f.session.transactionRevision, 0);
    });
  }

  for (final (status, code, message) in [
    (
      409,
      'transaction_flow_required',
      'Esta transacción se gestiona desde su transferencia o préstamo.',
    ),
    (
      404,
      'not_found',
      'La transacción ya no está disponible. Actualiza la lista.',
    ),
    (409, 'synthetic_error', fixtures.l.requestConflict),
    (503, 'synthetic_error', fixtures.l.connectionError),
  ]) {
    for (final editor in [false, true]) {
      testWidgets(
        'DELETE $status/$code error retains ${editor ? 'editor' : 'card'}',
        (tester) async {
          final f = DeleteFixture()
            ..deleteStatus = status
            ..code = code;
          addTearDown(f.close);
          await mountList(tester, f);
          if (editor) {
            await tester.ensureVisible(find.byType(TransactionCard));
            await tester.tap(find.byType(TransactionCard));
            await tester.pumpAndSettle();
          }
          final initial = f.feeds.length;
          await openDelete(tester);
          await confirmDelete(tester);
          expect(find.text(message), findsOneWidget);
          expect(find.text('Transacción eliminada'), findsNothing);
          expect(find.text('Deshacer'), findsNothing);
          expect(f.deleted, isFalse);
          expect(f.feeds.length, initial);
          expect(f.session.transactionRevision, 0);
          expect(
            find.byType(editor ? NewTransactionPage : TransactionCard),
            findsOneWidget,
          );
        },
      );
    }
  }

  for (final changes in [
    {'kind': 'transfer'},
    {'kind': 'loan'},
    {'kind': 'income', 'loan_id': '00000000-0000-4000-8000-000000000040'},
  ]) {
    testWidgets(
      '${changes.toString()} has no delete button in card, editor or Home',
      (tester) async {
        final f = DeleteFixture(changes: changes);
        addTearDown(f.close);
        await mountList(tester, f);
        expect(find.byTooltip(fixtures.l.deleteTransaction), findsNothing);
        await tester.ensureVisible(find.byType(TransactionCard));
        await tester.tap(find.byType(TransactionCard));
        await tester.pumpAndSettle();
        expect(find.byTooltip(fixtures.l.deleteTransaction), findsNothing);
        expect(find.byKey(const Key('save-transaction')), findsNothing);
        Navigator.of(tester.element(find.byType(NewTransactionPage))).pop();
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox.shrink());
        await mountList(tester, f, home: true);
        expect(find.byTooltip(fixtures.l.deleteTransaction), findsNothing);
        expect(f.deletes, isEmpty);
      },
    );
  }

  testWidgets('correction leg deletes and restores independently', (
    tester,
  ) async {
    final f = DeleteFixture(
      changes: {
        'category_id': edit.correctionOut,
        'transfer_group_id': '00000000-0000-4000-8000-000000000099',
      },
    );
    addTearDown(f.close);
    await mountList(tester, f);
    await tester.ensureVisible(find.byType(TransactionCard));
    await tester.tap(find.byType(TransactionCard));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('transaction-correction-locked')),
      findsOneWidget,
    );
    await openDelete(tester);
    await confirmDelete(tester);
    expect(f.deletes.length, 1);
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(f.restores.length, 1);
  });

  testWidgets('restore conflict stays deleted and explains references', (
    tester,
  ) async {
    final f = DeleteFixture()
      ..restoreStatus = 409
      ..code = 'restore_conflict';
    addTearDown(f.close);
    await mountList(tester, f);
    await openDelete(tester);
    await confirmDelete(tester);
    final initial = f.feeds.length;
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Restaura primero la cuenta y la categoría para recuperar esta transacción.',
      ),
      findsOneWidget,
    );
    expect(f.deleted, isTrue);
    expect(f.feeds.length, initial);
    expect(f.session.transactionRevision, 1);
  });

  testWidgets('Undo from previous user does not send restore', (tester) async {
    final f = DeleteFixture();
    addTearDown(f.close);
    await mountList(tester, f);
    await openDelete(tester);
    await confirmDelete(tester);
    f.session.user = null;
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(f.restores, isEmpty);
  });

  testWidgets('in-flight delete disables save and duplicate confirmation', (
    tester,
  ) async {
    final f = DeleteFixture()..deleteGate = Completer<void>();
    addTearDown(f.close);
    await edit.mountEditor(tester, f);
    await openDelete(tester);
    await confirmDelete(tester);
    expect(
      tester
          .widget<IconButton>(find.byKey(const Key('delete-transaction')))
          .onPressed,
      isNull,
    );
    final before = f.deletes.length;
    await tester.tap(find.byKey(const Key('save-transaction')));
    await tester.pump();
    expect(f.patches, isEmpty);
    expect(f.deletes.length, before);
    f.deleteGate!.complete();
    await tester.pumpAndSettle();
    expect(f.session.transactionRevision, 1);
  });
}
