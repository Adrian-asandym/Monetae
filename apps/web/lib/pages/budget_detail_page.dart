// Presentation adapted from Cashew pages/budgetPage.dart, James Kokoska,
// GPL-3.0: current-period header, timeline, category pie and transaction entries.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../api/api_client.dart';
import '../api/budget_detail_controller.dart';
import '../data/api_dtos.dart';
import '../l10n/app_localizations.dart';
import '../presentation/clock.dart';
import '../presentation/component_models.dart';
import '../presentation/currency_format.dart';
import '../presentation/report_presenter.dart';
import '../presentation/transaction_presenter.dart';
import '../session/session_controller.dart';
import '../theme/monetae_theme.dart';
import '../widgets/budget_card.dart';
import '../widgets/budget_goal_report_total.dart';
import '../widgets/category_icon.dart';
import '../widgets/category_pie_chart.dart';
import '../widgets/transaction_card.dart';
import 'new_transaction_page.dart';

class BudgetDetailPage extends StatefulWidget {
  const BudgetDetailPage({
    super.key,
    required this.session,
    required this.budgetId,
    this.today,
    this.animate = true,
  });
  final SessionController session;
  final String budgetId;
  final DateTime? today;
  final bool animate;

  @override
  State<BudgetDetailPage> createState() => _BudgetDetailPageState();
}

class _BudgetDetailPageState extends State<BudgetDetailPage> {
  late final BudgetDetailController _controller;
  bool _loadingMore = false;
  int _pageRevision = 0;
  ApiException? _pageError;
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _controller = BudgetDetailController(
      widget.session.api,
      id: widget.budgetId,
      today:
          widget.today ??
          PresentationClock.read(context)
              .toUtc()
              .subtract(const Duration(hours: 5)),
    );
    _controller.detail.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    _pageRevision++;
    setState(() {
      _loadingMore = false;
      _pageError = null;
      _selectedCategory = null;
    });
    await _controller.detail.load();
  }

  Future<void> _loadMore() async {
    final data = _controller.detail.data;
    if (data == null || _loadingMore || _controller.detail.loading) return;
    final revision = _pageRevision;
    setState(() {
      _loadingMore = true;
      _pageError = null;
    });
    try {
      await data.feed.loadMore();
    } on ApiException catch (e) {
      if (mounted && revision == _pageRevision) _pageError = e;
    } on Object {
      if (mounted && revision == _pageRevision) {
        _pageError = const ApiException(ApiErrorKind.unavailable);
      }
    }
    if (mounted && revision == _pageRevision) {
      setState(() => _loadingMore = false);
    }
  }

  Future<void> _edit(TransactionCardModel model) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NewTransactionPage(
          session: widget.session,
          transactionId: model.transaction.id,
        ),
      ),
    );
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.budgetDetailTitle),
        actions: [
          IconButton(
            tooltip: l.refresh,
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListenableBuilder(
            listenable: _controller.detail,
            builder: (context, _) {
              final block = _controller.detail;
              if (block.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (block.error != null) {
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(block.error!.message(l)),
                    TextButton(onPressed: _refresh, child: Text(l.retry)),
                  ],
                );
              }
              final data = block.data;
              if (data == null) return const SizedBox.shrink();
              final slices = presentCategoryReport(
                data.categories.rows,
                data.chartFeed.categories,
                CategoryReportRowKind.expense,
                l,
              )..sort((a, b) => b.weight.compareTo(a.weight));
              final date = DateFormat.yMMMd(l.localeName);
              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  key: const Key('budget-detail-scroll'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(HomeTokens.carouselGap),
                  children: [
                    BudgetCard(
                      budget: data.header,
                      today: _controller.today,
                      showHistory: false,
                      perDayTextColor: Theme.of(context).colorScheme.onSurface
                          .withValues(alpha: .65),
                    ),
                    const SizedBox(height: HomeTokens.carouselGap),
                    Text(
                      '${date.format(data.period.start)} – ${date.format(data.period.end)}',
                      key: const Key('budget-detail-period'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: MonetaeColors.of(context).muted),
                    ),
                    Text(
                      l.budgetSpent(
                        formatCurrency(
                          data.budget.reportTotal.reportAmount,
                          data.budget.currency,
                          l.localeName,
                        ),
                        formatCurrency(
                          data.budget.amount,
                          data.budget.currency,
                          l.localeName,
                        ),
                      ),
                      key: const Key('budget-detail-spent'),
                      textAlign: TextAlign.center,
                    ),
                    BudgetGoalReportTotal(
                      total: data.budget.reportTotal,
                      currency: data.budget.currency,
                    ),
                    if (data.foreignCount > 0)
                      Text(
                        l.budgetDetailForeignCount(data.foreignCount),
                        key: const Key('budget-detail-foreign'),
                        style: TextStyle(
                          color: MonetaeColors.of(context).muted,
                        ),
                      ),
                    if (data.hasLoanMovements)
                      Text(
                        l.budgetDetailLoansNotice,
                        key: const Key('budget-detail-loans'),
                        style: TextStyle(
                          color: MonetaeColors.of(context).muted,
                        ),
                      ),
                    const SizedBox(height: HomeTokens.categoryPadding),
                    Center(
                      child: CategoryPieChart(
                        slices: slices,
                        selectedId: _selectedCategory,
                        onSelected: (id) =>
                            setState(() => _selectedCategory = id),
                        emptyLabel: l.emptyChart,
                        animate: widget.animate,
                      ),
                    ),
                    for (final slice in slices)
                      ListTile(
                        key: Key('budget-category-${slice.id}'),
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: CategoryIcon(
                          source: slice.icon,
                          color: slice.color,
                        ),
                        title: Text(slice.label),
                        subtitle: Text(slice.percentLabel),
                        trailing: Text(slice.amountLabel),
                        selected: _selectedCategory == slice.id,
                        onTap: () => setState(() {
                          _selectedCategory = _selectedCategory == slice.id
                              ? null
                              : slice.id;
                        }),
                      ),
                    if (data.feed.transactions.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: HomeTokens.categoryPadding,
                        ),
                        child: Text(l.budgetDetailEmpty),
                      ),
                    _BudgetTransactions(
                      models: presentTransactions(
                        data.feed,
                        l,
                        homeToday: _controller.today,
                      ),
                      preferences:
                          widget.session.user?.preferences.transactionCard ??
                          const TransactionCardPreferencesDto(),
                      onEdit: _edit,
                    ),
                    if (_pageError != null) ...[
                      Text(
                        _pageError!.message(l),
                        key: const Key('budget-page-error'),
                      ),
                      TextButton(onPressed: _loadMore, child: Text(l.retry)),
                    ],
                    if (_loadingMore)
                      const Center(child: CircularProgressIndicator()),
                    if (data.feed.nextCursor != null && !_loadingMore)
                      TextButton(
                        key: const Key('budget-load-more'),
                        onPressed: _loadMore,
                        child: Text(l.loadMore),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The same daily headers and editable rows as Transactions, within this period.
class _BudgetTransactions extends StatelessWidget {
  const _BudgetTransactions({
    required this.models,
    required this.preferences,
    required this.onEdit,
  });
  final List<TransactionCardModel> models;
  final TransactionCardPreferencesDto preferences;
  final ValueChanged<TransactionCardModel> onEdit;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < models.length; i++) ...[
        if (preferences.showDate &&
            (i == 0 || models[i].dateKey != models[i - 1].dateKey))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              models[i].dateLabel,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: TransactionCard(
            model: models[i],
            preferences: preferences,
            onTap: () => onEdit(models[i]),
            onEdit: () => onEdit(models[i]),
          ),
        ),
      ],
    ],
  );
}
