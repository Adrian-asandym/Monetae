import 'dart:io';
import 'package:budget/loans/loanPage.dart';
import 'dart:convert';
import 'package:easy_localization/src/localization.dart';
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart' hide Table, Column;
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:budget/database/tables.dart';
import 'package:budget/loans/loan.dart';
import 'package:budget/loans/ledger.dart';
import 'package:budget/struct/databaseGlobal.dart';
import 'package:budget/struct/settings.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2024, 1, 31);
  final march = DateTime(2024, 3, 31);
  test('Amounts are exact in minor units, accept comma or point', () {
    expect(parseAmount('5,2', 2), 520);
    expect(parseAmount('0.0001', 4), 1);
    expect(parseAmount('100', 0), 100);
    for (final input in ['0', '-1', '1,2.3', 'NaN', '2.999']) {
      expect(parseAmount(input, 2), isNull);
    }
  });
  test('One-off amount and rate do not recur', () {
    for (final terms in [
      const LoanTerms(LoanMode.percent, 50000),
      const LoanTerms(LoanMode.amount, 500)
    ]) {
      for (final d in [start, march]) {
        expect(
            LoanBalance.at(10000, start, LoanTerms.read(terms.encode()), [], d)
                .total,
            10500);
      }
    }
  });
  test('Monthly anniversaries account for leap days and month ends', () {
    const terms = LoanTerms(LoanMode.monthly, 10000);
    expect(terms.periods(start, DateTime(2024, 2, 28)), 0);
    expect(terms.periods(start, DateTime(2024, 2, 29)), 1);
    expect(terms.periods(start, DateTime(2024, 3, 30)), 1);
    expect(terms.periods(start, march), 2);
  });
  test(
      'Daily/weekly use whole periods and remaining principal without compounding',
      () {
    for (final mode in [LoanMode.daily, LoanMode.weekly]) {
      final terms = LoanTerms(mode, 10000);
      final days = mode == LoanMode.daily ? 1 : 7;
      final first = start.add(Duration(days: days));
      final a = LoanBalance.at(10000, start, terms, [], first);
      final p = a.allocate(5100, first);
      expect([p.interest, p.principal], [100, 5000]);
      final b = LoanBalance.at(
          10000, start, terms, [p], first.add(Duration(days: days * 2)));
      expect([b.interest, b.total], [100, 5100]);
    }
  });
  test('Payment less than interest, early overpayment and rounding', () {
    const terms = LoanTerms(LoanMode.daily, 5000);
    final a = LoanBalance.at(100, start, terms, [], DateTime(2024, 2, 3));
    expect(a.interest, 2);
    expect(a.allocate(1, march).principal, 0);
    expect(() => a.allocate(103, march), throwsArgumentError);
    expect(() => a.allocate(0, march), throwsArgumentError);
    expect(() => a.allocate(1, DateTime(2023)), throwsArgumentError);
  });

  test(
      'Version 46 upgrade keeps legacy loans and does not recreate old returns',
      () async {
    final dir = await Directory.systemTemp.createTemp('monetae');
    final file = File('${dir.path}/test.db');
    var db = FinanceDatabase(NativeDatabase(file));
    try {
      await db.into(db.transactions).insert(Transaction(
          transactionPk: 'legacy',
          name: 'Juan',
          amount: -100,
          note: 'original',
          categoryFk: 'cat',
          walletFk: 'cash',
          dateCreated: start,
          income: false,
          type: TransactionSpecialType.credit,
          paid: false,
          skipPaid: false));
      for (final name in [
        'loan_terms',
        'loan_parent_fk',
        'loan_payment_id',
        'loan_interest'
      ]) {
        await db.customStatement('ALTER TABLE transactions DROP COLUMN $name');
      }
      await db.customStatement('PRAGMA user_version=46');
      await db.close();
      db = FinanceDatabase(NativeDatabase(file));
      final old = (await db.select(db.transactions).get()).single;
      expect(old.paid, isFalse);
      expect(old.loanTerms, isNull);
      expect(old.name, 'Juan');
      expect(old.amount, -100);
    } finally {
      await db.close();
      await dir.delete(recursive: true);
    }
  });

  group('SQLite', () {
    late FinanceDatabase db;
    late AllWallets wallets;
    setUp(() async {
      database = db = FinanceDatabase(NativeDatabase.memory());
      appStateSettings = {'selectedWalletPk': 'cash', 'sharedBudgets': false};
      final accounts = [
        for (final id in ['cash', 'yape', 'bank', 'usd'])
          TransactionWallet(
              walletPk: id,
              name: id,
              dateCreated: start,
              order: 0,
              currency: id == 'usd' ? 'usd' : 'pen',
              decimals: 2)
      ];
      wallets = AllWallets(
          list: accounts,
          indexedByPk: {for (final w in accounts) w.walletPk: w});
      for (final w in accounts) {
        await db.into(db.wallets).insert(w);
      }
      await db.into(db.categories).insert(TransactionCategory(
          categoryPk: 'cat',
          name: 'Personal',
          dateCreated: start,
          order: 0,
          income: false));
    });
    tearDown(() async => db.close());
    Future<LoanLedger> create(
        {bool debt = false, LoanTerms terms = const LoanTerms()}) async {
      await db.into(db.transactions).insert(Transaction(
          transactionPk: 'juan',
          name: 'Juan',
          amount: debt ? 200 : -100,
          note: 'original',
          categoryFk: 'cat',
          walletFk: 'cash',
          dateCreated: start,
          income: debt,
          type: debt
              ? TransactionSpecialType.debt
              : TransactionSpecialType.credit,
          paid: true,
          skipPaid: false,
          loanTerms: terms.encode()));
      return db.readLoan('juan');
    }

    Future<void> pay(LoanLedger loan, int amount, String wallet,
            {DateTime? date}) =>
        db.recordPayment(
            shown: loan,
            amount: amount,
            wallet: wallet,
            date: date ?? march,
            label: 'Abono',
            interestLabel: 'Intereses');
    Future<double> change(String id) async => (await (db.select(db.transactions)
              ..where((t) => t.walletFk.equals(id) & t.paid))
            .get())
        .fold<double>(0, (v, t) => v + t.amount);
    Future<List<Transaction>> ordinary() => (db.select(db.transactions)
          ..where((t) => db.onlyShowIfOnlyExpenseAndIncome(t, true)))
        .get();
    Future<double> total(bool credit) async => (await db
            .watchTotalWithCountOfCreditDebt(
                allWallets: wallets,
                isCredit: credit,
                selectedTab: null,
                cycleSettingsExtension: null)
            .first)!
        .total;

    testWidgets(
        'Collection form requires the receiving account and posts Yape from the UI',
        (tester) async {
      final loan = (await tester.runAsync(() => create()))!;
      Localization.load(const Locale('es'),
          translations: Translations(jsonDecode(
              File('assets/translations/generated/es.json')
                  .readAsStringSync())));
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: PaymentSheet(loan, wallets, 'Cobrar'))));
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'Cobrar');
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('yape').last);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
      await tester.enterText(find.byType(TextField), '101');
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      await tester.enterText(find.byType(TextField), '100');
      await tester.pumpAndSettle();
      // Use the real event loop while Drift commits the transaction.
      final action = tester.widget<FilledButton>(submit).onPressed!;
      await tester.runAsync(() async {
        await Function.apply(action, []);
      });
      await tester.pumpAndSettle();
      expect(await tester.runAsync(() => change('yape')), 100);
      expect(await tester.runAsync(() => change('cash')), -100);
    });

    test('Juan returns 100 via Yape, original cash entry and history survive',
        () async {
      final loan = await create();
      expect(await total(true), -100);
      await pay(loan, 10000, 'yape');
      final closed = await db.readLoan('juan');
      expect(closed.origin, loan.origin);
      expect(closed.balance(march).total, 0);
      expect(await change('cash'), -100);
      expect(await change('yape'), 100);
      expect(await ordinary(), isEmpty);
      expect(await total(true), 0);
      expect(
          (await db.watchAllCreditDebtTransactions(true, null).first)
              .single
              .name,
          'Juan');
      expect((await db.select(db.transactions).get()).length, 2);
      await db.undoReceipt('juan', closed.receipts.keys.last);
      expect(await total(true), -100);
      expect(await change('yape'), 0);
    });
    test('Borrow 200 at 5%, pay 100 via bank then 110 cash, only 10 spent',
        () async {
      final loan = await create(
          debt: true, terms: const LoanTerms(LoanMode.percent, 50000));
      expect(await total(false), 210);
      await pay(loan, 10000, 'bank');
      final partial = await db.readLoan('juan');
      expect(partial.balance(march).total, 11000);
      expect(await total(false), 110);
      await pay(partial, 11000, 'cash');
      final done = await db.readLoan('juan');
      expect(done.receipts.length, 2);
      expect(await change('cash'), 90);
      expect(await change('bank'), -100);
      expect((await ordinary()).single.amount, -10);
      expect(await total(false), 0);
      await expectLater(
          db.undoReceipt('juan', done.receipts.keys.first), throwsStateError);
    });
    test('Interest income goes to the chosen account. Undo reverses both parts',
        () async {
      final loan =
          await create(terms: const LoanTerms(LoanMode.monthly, 50000));
      await pay(loan, 11000, 'yape');
      final done = await db.readLoan('juan');
      expect(done.balance(DateTime(2025)).total, 0);
      expect((await ordinary()).single.amount, 10);
      expect(await change('yape'), 110);
      await db.undoReceipt('juan', done.receipts.keys.last);
      expect(await change('yape'), 0);
      expect(await ordinary(), isEmpty);
    });
    test(
        'Bad currency, future, out of order, stale and excessive payments are atomic',
        () async {
      final loan = await create();
      await expectLater(pay(loan, 100, 'usd'), throwsStateError);
      await expectLater(
          pay(loan, 100, 'bank',
              date: DateTime.now().add(const Duration(days: 2))),
          throwsStateError);
      await expectLater(pay(loan, 10001, 'yape'), throwsArgumentError);
      await pay(loan, 5000, 'bank');
      await expectLater(pay(loan, 5000, 'bank'), throwsStateError);
      await expectLater(
          pay(await db.readLoan('juan'), 100, 'bank', date: start),
          throwsStateError);
      expect(await change('bank'), 50);
      expect(await total(true), -50);
    });
  });
}
