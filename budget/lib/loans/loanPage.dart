import 'package:budget/database/tables.dart';
import 'package:budget/functions.dart';
import 'package:budget/pages/addTransactionPage.dart';
import 'package:budget/struct/databaseGlobal.dart';
import 'package:budget/widgets/openPopup.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'loan.dart';
import 'ledger.dart';

String money(AllWallets wallets, LoanLedger ledger, int units) =>
    convertToMoney(wallets, units / scaleFor(ledger.digits),
        decimals: ledger.digits, currencyKey: ledger.account.currency);

String termsText(LoanTerms terms, int digits) {
  final title = 'loan-${terms.mode.name}'.tr();
  if (terms.mode == LoanMode.none) return title;
  if (terms.mode == LoanMode.amount)
    return '$title · ${decimal(terms.value, digits)}';
  final rate = decimal(terms.value, 4).replaceFirst(RegExp(r'\.?0+$'), '');
  return '$title · $rate%';
}

class LoanTermsTile extends StatelessWidget {
  final LoanTerms terms;
  final int digits;
  final ValueChanged<LoanTerms> onChanged;
  const LoanTermsTile(this.terms, this.digits, this.onChanged, {super.key});

  @override
  Widget build(BuildContext context) => ListTile(
      leading: const Icon(Icons.percent_rounded),
      title: Text('loan-interest'.tr()),
      subtitle: Text(termsText(terms, digits)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () async {
        var mode = terms.mode;
        var input = mode == LoanMode.none
            ? ''
            : decimal(terms.value, mode == LoanMode.amount ? digits : 4);
        final result = await showDialog<LoanTerms>(
            context: context,
            builder: (context) => StatefulBuilder(builder: (context, refresh) {
                  final fixed = mode == LoanMode.amount;
                  final units = mode == LoanMode.none
                      ? 0
                      : parseAmount(input, fixed ? digits : 4);
                  return AlertDialog(
                      title: Text('loan-interest'.tr()),
                      content: SingleChildScrollView(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                        DropdownButtonFormField<LoanMode>(
                            value: mode,
                            isExpanded: true,
                            items: [
                              for (final option in LoanMode.values)
                                DropdownMenuItem(
                                    value: option,
                                    child: Text('loan-${option.name}'.tr()))
                            ],
                            onChanged: (next) => refresh(() {
                                  mode = next!;
                                  input = '';
                                })),
                        if (mode != LoanMode.none) ...[
                          const SizedBox(height: 16),
                          TextFormField(
                              key: ValueKey(mode),
                              initialValue: input,
                              autofocus: true,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: InputDecoration(
                                  labelText:
                                      fixed ? 'amount'.tr() : 'loan-rate'.tr(),
                                  suffixText: fixed ? null : '%',
                                  errorText: units == null && input.isNotEmpty
                                      ? 'loan-invalid'.tr()
                                      : null),
                              onChanged: (s) => refresh(() => input = s)),
                          const SizedBox(height: 12),
                          Text(
                              (mode == LoanMode.percent || fixed
                                      ? 'loan-once'
                                      : 'loan-simple')
                                  .tr(),
                              style: Theme.of(context).textTheme.bodySmall)
                        ],
                      ])),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text('cancel'.tr())),
                        FilledButton(
                            onPressed: units == null
                                ? null
                                : () => Navigator.pop(
                                    context, LoanTerms(mode, units)),
                            child: Text('loan-save'.tr()))
                      ]);
                }));
        if (result != null && context.mounted) onChanged(result);
      });
}

class LoanStatus extends StatelessWidget {
  final String id;
  const LoanStatus(this.id, {super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<LoanLedger>(
      stream: database.watchLoan(id),
      builder: (context, snapshot) {
        final loan = snapshot.data;
        if (loan == null) return const SizedBox.shrink();
        final due = loan.balance(DateTime.now()).total;
        return Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
                padding: const EdgeInsetsDirectional.only(
                    start: 12, top: 10, bottom: 3),
                child: Text(
                    due == 0
                        ? 'loan-closed'.tr()
                        : '${"loan-pending".tr()} · ${money(context.watch<AllWallets>(), loan, due)}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary))));
      });
}

class LoanPage extends StatefulWidget {
  final String id;
  const LoanPage(this.id, {super.key});
  @override
  State<LoanPage> createState() => _LoanPageState();
}

class _LoanPageState extends State<LoanPage> {
  late final stream = database.watchLoan(widget.id);
  bool busy = false;
  Future<void> undo(String receipt) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: Text('loan-undo'.tr()),
                content: Text('loan-undo-info'.tr()),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: Text('cancel'.tr())),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text('loan-undo'.tr()))
                ]));
    if (confirmed != true || !mounted || busy) return;
    setState(() => busy = true);
    try {
      await database.undoReceipt(widget.id, receipt);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('loan-error'.tr())));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallets = context.watch<AllWallets>();
    final theme = Theme.of(context);
    return StreamBuilder<LoanLedger>(
        stream: stream,
        builder: (context, snap) {
          final loan = snap.data;
          if (loan == null || snap.hasError)
            return Scaffold(
                appBar: AppBar(),
                body: Center(
                    child: snap.hasError
                        ? Text('loan-error'.tr())
                        : const CircularProgressIndicator()));
          final origin = loan.origin;
          final now = DateTime.now();
          final balance = loan.balance(now);
          final receipts = loan.receipts;
          String cash(int units) => money(wallets, loan, units);
          String date(DateTime d) =>
              MaterialLocalizations.of(context).formatMediumDate(d);
          final action = (origin.income ? 'loan-pay' : 'loan-receive').tr();
          return Scaffold(
              appBar: AppBar(
                  title: Text(origin.name.isEmpty ? 'loans'.tr() : origin.name),
                  actions: [
                    if (receipts.isEmpty)
                      IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: 'edit'.tr(),
                          onPressed: () => Navigator.of(context)
                              .pushReplacement(MaterialPageRoute(
                                  builder: (_) => AddTransactionPage(
                                      transaction: origin,
                                      routesToPopAfterDelete:
                                          RoutesToPopAfterDelete.One))))
                  ]),
              body: SafeArea(
                  child: ListView(padding: const EdgeInsets.all(16), children: [
                Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(22)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((balance.total == 0
                                  ? 'loan-closed'
                                  : origin.income
                                      ? 'you-owe'
                                      : 'you-get')
                              .tr()),
                          const SizedBox(height: 5),
                          Text(cash(balance.total),
                              style: theme.textTheme.headlineMedium
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 14),
                          Text(
                              '${"loan-principal".tr()}  ${cash(balance.principal)}'),
                          Text(
                              '${"loan-interest".tr()}  ${cash(balance.interest)}'),
                          const Divider(height: 24),
                          Text(termsText(loan.terms, loan.digits)),
                        ])),
                if (balance.total > 0) ...[
                  const SizedBox(height: 14),
                  FilledButton.icon(
                      onPressed: busy ||
                              loanDay(origin.dateCreated).isAfter(loanDay(now))
                          ? null
                          : () => showModalBottomSheet<void>(
                              context: context,
                              isScrollControlled: true,
                              useSafeArea: true,
                              builder: (_) =>
                                  PaymentSheet(loan, wallets, action)),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(action)),
                ],
                const SizedBox(height: 24),
                Text('loan-history'.tr(), style: theme.textTheme.titleMedium),
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                        '${(origin.income ? "borrowed" : "lent").tr()} · ${loan.account.name}'),
                    subtitle: Text([
                      date(origin.dateCreated),
                      if (origin.note.isNotEmpty) origin.note
                    ].join('\n')),
                    trailing: Text(cash(minor(origin.amount, loan.digits)))),
                for (final receipt in receipts.values) ...[
                  const Divider(height: 1),
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                          '${date(receipt.first.dateCreated)} · ${wallets.indexedByPk[receipt.first.walletFk]?.name ?? ""}'),
                      subtitle: Text(receipt
                          .map((e) =>
                              '${(e.loanInterest == true ? "loan-interest" : "loan-principal").tr()}  ${cash(minor(e.amount, loan.digits))}')
                          .join('\n')),
                      trailing: Text(cash(receipt.fold<int>(
                          0, (v, e) => v + minor(e.amount, loan.digits))))),
                ],
                if (receipts.isNotEmpty)
                  Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                          onPressed:
                              busy ? null : () => undo(receipts.keys.last),
                          icon: const Icon(Icons.undo_rounded),
                          label: Text('loan-undo'.tr()))),
              ])));
        });
  }
}

class PaymentSheet extends StatefulWidget {
  final LoanLedger loan;
  final AllWallets wallets;
  final String action;
  const PaymentSheet(this.loan, this.wallets, this.action, {super.key});
  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<PaymentSheet> {
  LoanLedger get loan => widget.loan;
  DateTime date = DateTime.now();
  late final eligible = widget.wallets.list
      .where((w) =>
          w.currency == loan.account.currency && w.decimals == loan.digits)
      .toList();
  late String? wallet = eligible.length == 1 ? eligible.single.walletPk : null;
  late final controller = TextEditingController(
      text: decimal(loan.balance(date).total, loan.digits));
  bool busy = false;
  bool failed = false;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> submit(int units) async {
    if (busy || wallet == null) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await database.recordPayment(
          shown: loan,
          amount: units,
          wallet: wallet!,
          date: date,
          label: widget.action,
          interestLabel: 'loan-interests'.tr());
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted)
        setState(() {
          failed = true;
          busy = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final balance = loan.balance(date);
    final units = parseAmount(controller.text, loan.digits);
    final valid = units != null && units <= balance.total;
    final part = valid ? balance.allocate(units, date) : null;
    String cash(int n) => money(widget.wallets, loan, n);
    final theme = Theme.of(context);
    return SafeArea(
        child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
                22, 20, 22, MediaQuery.viewInsetsOf(context).bottom + 22),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(widget.action, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 18),
                  DropdownButtonFormField<String>(
                      value: wallet,
                      isExpanded: true,
                      decoration: InputDecoration(
                          labelText:
                              (loan.origin.income ? 'loan-from' : 'loan-to')
                                  .tr(),
                          prefixIcon: const Icon(
                              Icons.account_balance_wallet_outlined)),
                      items: [
                        for (final w in eligible)
                          DropdownMenuItem(
                              value: w.walletPk, child: Text(w.name))
                      ],
                      onChanged: busy
                          ? null
                          : (value) => setState(() => wallet = value)),
                  if (eligible.length != widget.wallets.list.length)
                    Text('loan-currency'.tr(),
                        style: theme.textTheme.bodySmall),
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.calendar_today_outlined),
                      title: Text(MaterialLocalizations.of(context)
                          .formatMediumDate(date)),
                      trailing: const Icon(Icons.expand_more_rounded),
                      onTap: busy
                          ? null
                          : () async {
                              final first = loan.entries.isEmpty
                                  ? loan.origin.dateCreated
                                  : loan.entries.last.dateCreated;
                              final day = await showDatePicker(
                                  context: context,
                                  initialDate: date,
                                  firstDate: first,
                                  lastDate: DateTime.now());
                              if (day == null || !mounted) return;
                              setState(() {
                                final now = DateTime.now();
                                date = day.copyWith(
                                    hour: now.hour,
                                    minute: now.minute,
                                    second: now.second);
                                if (date.isBefore(first)) date = first;
                                if (units == balance.total)
                                  controller.text = decimal(
                                      loan.balance(date).total, loan.digits);
                              });
                            }),
                  TextField(
                      controller: controller,
                      enabled: !busy,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                          labelText: 'amount'.tr(),
                          errorText: valid ? null : 'loan-invalid'.tr(),
                          helperText:
                              '${"loan-pending".tr()} · ${cash(balance.total)}',
                          suffixIcon: TextButton(
                              onPressed: () => setState(() => controller.text =
                                  decimal(balance.total, loan.digits)),
                              child: Text('loan-all'.tr())))),
                  const SizedBox(height: 14),
                  if (part != null) ...[
                    Text(
                        '${"loan-interest".tr()}  ${cash(part.interest)}    ·    ${"loan-principal".tr()}  ${cash(part.principal)}'),
                    const SizedBox(height: 6),
                    Text(
                        '${"loan-left".tr()}  ${cash(balance.total - part.total)}',
                        style: theme.textTheme.titleMedium),
                  ],
                  if (failed)
                    Text('loan-error'.tr(),
                        style: TextStyle(color: theme.colorScheme.error)),
                  const SizedBox(height: 18),
                  FilledButton(
                      onPressed: busy || !valid || wallet == null
                          ? null
                          : () => submit(units),
                      child: Text(widget.action))
                ])));
  }
}
