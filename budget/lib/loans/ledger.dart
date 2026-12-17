import 'package:budget/database/tables.dart';
import 'package:budget/struct/databaseGlobal.dart';
import 'package:drift/drift.dart';
import 'loan.dart';

extension LoanRecord on Transaction {
  bool get isLoanOrigin =>
      type == TransactionSpecialType.credit ||
      type == TransactionSpecialType.debt;
  String? get ledgerId =>
      loanParentFk ?? (isLoanOrigin && paid ? transactionPk : null);
}

class LoanLedger {
  final Transaction origin;
  final List<Transaction> entries;
  final TransactionWallet account;
  LoanLedger(this.origin, this.entries, this.account);
  int get digits => account.decimals;
  LoanTerms get terms => LoanTerms.read(origin.loanTerms);
  LoanBalance balance(DateTime date) => LoanBalance.at(
      minor(origin.amount, digits),
      origin.dateCreated,
      terms,
      entries.map((e) => LoanPart(
          e.dateCreated,
          e.loanInterest == true ? 0 : minor(e.amount, digits),
          e.loanInterest == true ? minor(e.amount, digits) : 0)),
      date);

  Map<String, List<Transaction>> get receipts {
    final grouped = <String, List<Transaction>>{};
    for (final entry in entries) {
      (grouped[entry.loanPaymentId!] ??= []).add(entry);
    }
    return grouped;
  }
}

extension LoanStore on FinanceDatabase {
  SimpleSelectStatement<$TransactionsTable, Transaction> paymentsFor(
          String id) =>
      select(transactions)
        ..where((t) => t.loanParentFk.equals(id))
        ..orderBy([
          (t) => OrderingTerm.asc(t.dateCreated),
          (t) => OrderingTerm.asc(t.rowId)
        ]);

  Future<LoanLedger> readLoan(String id) async {
    final source = await getTransactionFromPk(id);
    if (!source.isLoanOrigin || !source.paid) throw StateError('Inactive loan');
    return LoanLedger(source, await paymentsFor(id).get(),
        await getWalletInstance(source.walletFk));
  }

  Stream<LoanLedger> watchLoan(String id) => (select(transactions)
            ..where(
                (t) => t.transactionPk.equals(id) | t.loanParentFk.equals(id))
            ..orderBy([
              (t) => OrderingTerm.asc(t.dateCreated),
              (t) => OrderingTerm.asc(t.rowId)
            ]))
          .watch()
          .asyncMap((rows) async {
        final source = rows.firstWhere((t) => t.transactionPk == id);
        return LoanLedger(
            source,
            rows.where((t) => t.loanParentFk == id).toList(),
            await getWalletInstance(source.walletFk));
      });

  Future<void> recordPayment(
          {required LoanLedger shown,
          required int amount,
          required String wallet,
          required DateTime date,
          required String label,
          required String interestLabel}) =>
      transaction(() async {
        final loan = await readLoan(shown.origin.transactionPk);
        final original = loan.origin;
        final destination = await getWalletInstance(wallet);
        if (shown.origin != original ||
            shown.entries.length != loan.entries.length ||
            shown.account != loan.account ||
            destination.currency != loan.account.currency ||
            destination.decimals != loan.digits ||
            loanDay(date).isAfter(loanDay(DateTime.now()))) {
          throw StateError('Check the loan and account again');
        }
        final part = loan.balance(date).allocate(amount, date);
        if (loan.entries.isNotEmpty &&
            loanDay(loan.entries.last.dateCreated).isAfter(loanDay(date))) {
          throw StateError('Out of sequence');
        }
        final income = !original.income;
        final receipt = uuid.v4();
        for (final interest in [false, true]) {
          final units = interest ? part.interest : part.principal;
          if (units == 0) continue;
          var category = original.categoryFk;
          if (interest) {
            category = 'monetae-interest-${income ? "in" : "out"}';
            await into(categories).insert(
                TransactionCategory(
                    categoryPk: category,
                    name: interestLabel,
                    order: (await select(categories).get()).length,
                    dateCreated: DateTime.now(),
                    dateTimeModified: DateTime.now(),
                    income: income,
                    emojiIconName: '💰'),
                mode: InsertMode.insertOrIgnore);
          }
          final title =
              '${interest ? interestLabel : label} · ${original.name}'.trim();
          await into(transactions).insert(Transaction(
              transactionPk: uuid.v4(),
              name: title.length > NAME_LIMIT
                  ? (interest ? interestLabel : label)
                  : title,
              amount: (income ? units : -units) / scaleFor(loan.digits),
              categoryFk: category,
              subCategoryFk: interest ? null : original.subCategoryFk,
              note: '',
              walletFk: wallet,
              dateCreated: date,
              dateTimeModified: DateTime.now(),
              income: income,
              paid: true,
              skipPaid: false,
              loanParentFk: original.transactionPk,
              loanInterest: interest,
              loanPaymentId: receipt));
        }
      });

  Future<void> undoReceipt(String id, String receipt) => transaction(() async {
        final loan = await readLoan(id);
        if (loan.entries.last.loanPaymentId != receipt)
          throw StateError('Not the latest payment');
        final ids =
            loan.receipts[receipt]!.map((t) => t.transactionPk).toList();
        for (final key in ids) {
          await into(deleteLogs).insert(DeleteLogsCompanion.insert(
              type: DeleteLogType.Transaction,
              entryPk: key,
              dateTimeModified: Value(DateTime.now())));
        }
        await (delete(transactions)..where((t) => t.transactionPk.isIn(ids)))
            .go();
      });
}
