// Presentation flow adapted from Cashew pages/addTransactionPage.dart
// deleteTransactionPopup and widgets/openPopup.dart openDeletePopup (GPL-3.0,
// James Kokoska). Monetae uses API soft deletion and offers restore via Undo.
import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../data/api_dtos.dart';
import '../../l10n/app_localizations.dart';
import '../../session/session_controller.dart';

bool canDeleteTransaction(TransactionDto transaction) =>
    transaction.loanId == null &&
    (transaction.kind == TransactionKind.income ||
        transaction.kind == TransactionKind.expense);

// Prevent overlapping confirmations/writes for a record, including across routes.
// Expando does not retain sessions after they leave the widget tree.
final _pendingDeletes = Expando<Set<String>>();

String _errorMessage(ApiException error, AppLocalizations l) {
  if (error.statusCode == 404) return l.transactionNotFound;
  return switch (error.problem?.code) {
    'transaction_flow_required' => l.transactionDeleteFlowRequired,
    'restore_conflict' => l.transactionRestoreConflict,
    _ => error.message(l),
  };
}

Future<void> deleteTransactionWithUndo(
  BuildContext context, {
  required SessionController session,
  required TransactionDto transaction,
  bool popAfterDelete = false,
  ValueChanged<bool>? onBusyChanged,
}) async {
  final userId = session.user?.id;
  if (userId == null || !canDeleteTransaction(transaction)) return;
  final pending = _pendingDeletes[session] ??= <String>{};
  if (!pending.add(transaction.id)) return;
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final route = ModalRoute.of(context);
  void showError(ApiException error) {
    if (session.user?.id == userId && messenger.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(_errorMessage(error, l))));
    }
  }

  onBusyChanged?.call(true);
  try {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        icon: const Icon(Icons.delete_outlined),
        title: Text(l.confirmDeleteTransaction),
        content: transaction.title.trim().isEmpty
            ? null
            : Text(transaction.title),
        actions: [
          TextButton(
            key: const Key('cancel-delete-transaction'),
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(l.cancelDeleteTransaction),
          ),
          TextButton(
            key: const Key('confirm-delete-transaction'),
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(l.deleteTransaction),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted || session.user?.id != userId) {
      return;
    }
    await session.api.deleteTransaction(transaction.id);
    if (session.user?.id != userId) return;
    session.transactionCreated();
    if (context.mounted && popAfterDelete && route?.isCurrent == true) {
      navigator.pop();
    }
    if (!messenger.mounted) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l.transactionDeleted),
        action: SnackBarAction(
          label: l.undoDeleteTransaction,
          onPressed: () async {
            if (session.user?.id != userId) return;
            try {
              await session.api.restoreTransaction(transaction.id);
              if (session.user?.id == userId) session.transactionCreated();
            } on ApiException catch (error) {
              showError(error);
            } on Object {
              showError(const ApiException(ApiErrorKind.unavailable));
            }
          },
        ),
      ),
    );
  } on ApiException catch (error) {
    showError(error);
  } on Object {
    showError(const ApiException(ApiErrorKind.unavailable));
  } finally {
    pending.remove(transaction.id);
    onBusyChanged?.call(false);
  }
}
