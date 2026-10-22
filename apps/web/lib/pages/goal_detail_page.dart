// Presentation adapted from Cashew pages/objectivePage.dart:278–549, 565–605.
// Copyright (C) 2023 James Kokoska, GPL-3.0. Modified for Monetae: typed API,
// server-owned progress, save/spend goals, cursor pagination and editable rows.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../api/api_client.dart';
import '../api/goal_detail_controller.dart';
import '../data/api_dtos.dart';
import '../l10n/app_localizations.dart';
import '../presentation/budget_calculations.dart';
import '../presentation/category_icon_source.dart';
import '../presentation/clock.dart';
import '../presentation/component_models.dart';
import '../presentation/currency_format.dart';
import '../presentation/decimal_progress.dart';
import '../presentation/transaction_presenter.dart';
import '../session/session_controller.dart';
import '../theme/monetae_theme.dart';
import '../widgets/budget_goal_report_total.dart';
import '../widgets/category_icon.dart';
import '../widgets/transaction_card.dart';
import 'new_transaction_page.dart';

class GoalDetailPage extends StatefulWidget {
  const GoalDetailPage({
    super.key,
    required this.session,
    required this.goalId,
    this.today,
  });
  final SessionController session;
  final String goalId;
  final DateTime? today;

  @override
  State<GoalDetailPage> createState() => _GoalDetailPageState();
}

class _GoalDetailPageState extends State<GoalDetailPage> {
  late final GoalDetailController _controller;
  late final DateTime _today;
  bool _loadingMore = false;
  int _pageRevision = 0;
  ApiException? _pageError;
  final _loadedCursors = <String>{};

  @override
  void initState() {
    super.initState();
    _today =
        widget.today ??
        PresentationClock.read(context)
            .toUtc()
            .subtract(const Duration(hours: 5));
    _controller = GoalDetailController(widget.session.api, id: widget.goalId);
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
      _loadedCursors.clear();
    });
    await _controller.detail.load();
  }

  Future<void> _loadMore() async {
    final data = _controller.detail.data;
    if (data == null || _loadingMore || _controller.detail.loading) return;
    final cursor = data.feed.nextCursor;
    if (cursor == null) return;
    final revision = _pageRevision;
    setState(() {
      _loadingMore = true;
      _pageError = null;
    });
    try {
      if (_loadedCursors.contains(cursor)) {
        throw const ApiException(ApiErrorKind.unavailable);
      }
      await data.feed.loadMore();
      if (mounted && revision == _pageRevision) _loadedCursors.add(cursor);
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
        title: Text(l.goalDetailTitle),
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
                return const Center(
                  child: CircularProgressIndicator(
                    key: Key('goal-detail-loading'),
                  ),
                );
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
              final models = presentTransactions(
                data.feed,
                l,
                homeToday: _today,
              );
              final preferences =
                  widget.session.user?.preferences.transactionCard ??
                  const TransactionCardPreferencesDto();
              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  key: const Key('goal-detail-scroll'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(HomeTokens.carouselGap),
                  children: [
                    _GoalHeader(goal: data.goal, today: _today),
                    BudgetGoalReportTotal(
                      total: data.goal.reportTotal,
                      currency: data.goal.currency,
                    ),
                    const SizedBox(height: HomeTokens.categoryPadding),
                    if (models.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: HomeTokens.categoryPadding,
                        ),
                        child: Text(
                          l.goalDetailEmpty,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    for (var i = 0; i < models.length; i++) ...[
                      if (preferences.showDate &&
                          (i == 0 ||
                              models[i].dateKey != models[i - 1].dateKey))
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
                          onTap: () => _edit(models[i]),
                          onEdit: () => _edit(models[i]),
                        ),
                      ),
                    ],
                    if (_pageError != null) ...[
                      Text(
                        _pageError!.message(l),
                        key: const Key('goal-page-error'),
                      ),
                      TextButton(onPressed: _loadMore, child: Text(l.retry)),
                    ],
                    if (_loadingMore)
                      const Center(child: CircularProgressIndicator()),
                    if (data.feed.nextCursor != null &&
                        !_loadingMore &&
                        _pageError == null)
                      TextButton(
                        key: const Key('goal-load-more'),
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

/// Measurements from objectivePage.dart: 250 dp circle, 5/10 dp strokes,
/// 40 dp icon, 28 dp percentage, 18/13 dp amounts, 21 dp dates, 16 dp status.
abstract final class _GoalHeaderTokens {
  static const circleSize = 250.0;
  static const trackStroke = 5.0;
  static const progressStroke = 10.0;
  static const iconSize = 40.0;
  // Cashew CategoryIcon adds sizePadding once to the diameter (40 + 30).
  static const iconPadding = 15.0;
  static const percentSize = 28.0;
  static const amountSize = 18.0;
  static const targetSize = 13.0;
  static const dateSize = 21.0;
  static const statusSize = 16.0;
}

class _GoalHeader extends StatelessWidget {
  const _GoalHeader({required this.goal, required this.today});
  final GoalDto goal;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = MonetaeColors.of(context).muted;
    final color = presentationColor(
      goal.color,
      fallback: theme.colorScheme.primary,
    );
    final progress = DecimalProgress.fromAmounts(
      goal.progressAmount,
      goal.targetAmount,
    );
    final perDay = goalPerDayLabel(l, goal, today);
    String dateLabel(DateTime date) {
      final label = DateFormat.MMMMd(l.localeName).format(date);
      return date.year == today.year
          ? label
          : '$label, ${DateFormat.y(l.localeName).format(date)}';
    }

    final start = dateLabel(transactionCalendarDate(goal.createdAt));
    final dates = goal.dueOn == null
        ? start
        : '$start – ${dateLabel(DateTime.parse(goal.dueOn!))}';
    return Column(
      children: [
        Text(
          goal.name,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          goal.kind == GoalKind.save ? l.savingsGoal : l.spendingGoal,
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: HomeTokens.categoryPadding),
        SizedBox.square(
          dimension: _GoalHeaderTokens.circleSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: CircularProgressIndicator(
                    value: 1,
                    strokeWidth: _GoalHeaderTokens.trackStroke,
                    color: theme.colorScheme.secondaryContainer,
                  ),
                ),
              ),
              Positioned.fill(
                // Geometry caps at 100%; the text below announces the actual
                // percentage, including exceeded goals, without a progress-bar
                // semantics role (which requires a value in 0–100%).
                child: ExcludeSemantics(
                  child: CircularProgressIndicator(
                    key: const Key('goal-detail-progress'),
                    value: progress.fraction,
                    strokeWidth: _GoalHeaderTokens.progressStroke,
                    strokeCap: StrokeCap.round,
                    color: pastel(color, theme.brightness, .4),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(HomeTokens.categoryPadding),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(
                        _GoalHeaderTokens.iconPadding,
                      ),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: pastel(color, theme.brightness, .7),
                      ),
                      child: CategoryIcon(
                        source: CategoryIconSource.resolve(goal.icon),
                        color: color,
                        size: _GoalHeaderTokens.iconSize,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l.percent(progress.percent),
                      semanticsLabel:
                          '${l.progress}: ${l.percent(progress.percent)}',
                      style: const TextStyle(
                        fontSize: _GoalHeaderTokens.percentSize,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: formatCurrency(
                                goal.progressAmount,
                                goal.currency,
                                l.localeName,
                              ),
                            ),
                            TextSpan(
                              text: l.goalAmounts(
                                '',
                                formatCurrency(
                                  goal.targetAmount,
                                  goal.currency,
                                  l.localeName,
                                ),
                              ),
                              style: TextStyle(
                                fontSize: _GoalHeaderTokens.targetSize,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                        key: const Key('goal-detail-amounts'),
                        style: const TextStyle(
                          fontSize: _GoalHeaderTokens.amountSize,
                        ),
                      ),
                    ),
                    Text(
                      goal.kind == GoalKind.save
                          ? l.goalDetailSaved
                          : l.goalDetailSpent,
                      style: TextStyle(
                        fontSize: _GoalHeaderTokens.targetSize,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: HomeTokens.categoryPadding),
        Text(
          dates,
          key: const Key('goal-detail-dates'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: _GoalHeaderTokens.dateSize,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (goal.dueOn == null) ...[
          const SizedBox(height: 12),
          Text(
            l.goalNoDueDate,
            style: TextStyle(
              fontSize: _GoalHeaderTokens.statusSize,
              color: muted,
            ),
          ),
        ],
        if (perDay != null) ...[
          const SizedBox(height: 12),
          Text(
            perDay,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: _GoalHeaderTokens.statusSize),
          ),
        ],
        const SizedBox(height: HomeTokens.carouselGap),
      ],
    );
  }
}
