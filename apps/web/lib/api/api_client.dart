import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/api_dtos.dart';
import '../data/transaction_update_request.dart';
import '../data/account_create_dto.dart';
import '../data/goal_create_dto.dart';
import '../data/budget_create_dto.dart';
import '../data/balance_correction_dtos.dart';
import '../l10n/app_localizations.dart';
import 'browser_environment.dart';
import 'report_query.dart';

enum ApiErrorKind {
  unauthorized,
  forbidden,
  conflict,
  validation,
  rateLimit,
  unavailable,
}

final class ApiException implements Exception {
  const ApiException(this.kind, {this.problem, this.statusCode});
  final int? statusCode;
  final ApiErrorKind kind;
  final ProblemDto? problem;

  String message(AppLocalizations l) => switch (kind) {
    ApiErrorKind.unauthorized => l.sessionRequired,
    ApiErrorKind.forbidden => l.requestForbidden,
    ApiErrorKind.conflict => l.requestConflict,
    ApiErrorKind.validation => l.requestInvalid,
    ApiErrorKind.rateLimit => l.tooManyAttempts,
    ApiErrorKind.unavailable => l.connectionError,
  };
}

String? csrfFromCookies(String cookies) {
  for (final part in cookies.split(';')) {
    final split = part.indexOf('=');
    if (split >= 0 && part.substring(0, split).trim() == 'monetae_csrf') {
      final value = part.substring(split + 1).trim();
      return value.isEmpty ? null : value;
    }
  }
  return null;
}

/// Same-origin only. Session cookies remain under the browser's control;
/// the readable CSRF cookie is read anew after every server rotation.
final class ApiClient {
  ApiClient({http.Client? client, String Function()? cookies})
    : _client = client ?? createBrowserClient(),
      _cookies = cookies ?? readBrowserCookies;

  final http.Client _client;
  final String Function() _cookies;
  void Function()? onUnauthorized;
  int _sessionRevision = 0;

  Future<Map<String, Object?>> _request(
    String method,
    String path, {
    Map<String, Object>? query,
    Map<String, Object?>? body,
    String? idempotencyKey,
  }) async {
    final revision = _sessionRevision;
    final uri = Uri(path: '/api/v1/$path', queryParameters: query);
    final headers = <String, String>{'Accept': 'application/json'};
    if (idempotencyKey != null) headers['Idempotency-Key'] = idempotencyKey;
    if (method != 'GET') {
      final csrf = csrfFromCookies(_cookies());
      if (csrf != null) headers['X-CSRF-Token'] = csrf;
    }
    if (body != null) headers['Content-Type'] = 'application/json';
    http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      response = await http.Response.fromStream(await _client.send(request));
    } on http.ClientException {
      throw const ApiException(ApiErrorKind.unavailable);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      ProblemDto? problem;
      try {
        problem = ProblemDto.fromJson(
          jsonDecode(response.body) as Map<String, Object?>,
        );
      } on Object {
        // A proxy's HTML error is still a typed HTTP failure, never UI content.
      }
      final kind = switch (response.statusCode) {
        401 => ApiErrorKind.unauthorized,
        403 => ApiErrorKind.forbidden,
        409 => ApiErrorKind.conflict,
        422 => ApiErrorKind.validation,
        429 => ApiErrorKind.rateLimit,
        _ => ApiErrorKind.unavailable,
      };
      // Ignore an old session's late failure after a successful login/logout.
      if (kind == ApiErrorKind.unauthorized && revision == _sessionRevision) {
        onUnauthorized?.call();
      }
      throw ApiException(
        kind,
        problem: problem,
        statusCode: response.statusCode,
      );
    }
    try {
      return jsonDecode(response.body) as Map<String, Object?>;
    } on Object {
      throw const ApiException(ApiErrorKind.unavailable);
    }
  }

  Future<CurrentUserDto> currentUser() async =>
      CurrentUserDto.fromJson(await _request('GET', 'users/me'));

  Future<AccountDto> createAccount(AccountCreateDto account) async =>
      AccountDto.fromJson(
        await _request('POST', 'accounts', body: account.toJson()),
      );

  Future<BalanceCorrectionPageDto> balanceCorrections({
    String? fromAccountId,
    String? toAccountId,
    String? fromCurrency,
    String? toCurrency,
    String? cursor,
    int limit = 1,
  }) async => BalanceCorrectionPageDto.fromJson(
    await _request(
      'GET',
      'balance-corrections',
      query: {
        'limit': limit.toString(),
        'from_account_id': ?fromAccountId,
        'to_account_id': ?toAccountId,
        'from_currency': ?fromCurrency,
        'to_currency': ?toCurrency,
        'cursor': ?cursor,
      },
    ),
  );

  Future<BalanceCorrectionDto> createBalanceCorrection(
    BalanceCorrectionCreateDto correction, {
    required String idempotencyKey,
  }) async => BalanceCorrectionDto.fromJson(
    await _request(
      'POST',
      'balance-corrections',
      body: correction.toJson(),
      idempotencyKey: idempotencyKey,
    ),
  );

  Future<TransactionDto> createTransaction(
    TransactionCreateDto transaction, {
    required String idempotencyKey,
  }) async => TransactionDto.fromJson(
    await _request(
      'POST',
      'transactions',
      body: transaction.toJson(),
      idempotencyKey: idempotencyKey,
    ),
  );

  Future<ActionResultDto> deleteTransaction(String id) async =>
      ActionResultDto.fromJson(await _request('DELETE', 'transactions/$id'));

  Future<TransactionDto> restoreTransaction(String id) async =>
      TransactionDto.fromJson(
        await _request('POST', 'transactions/$id/restore'),
      );

  Future<TransactionDto> transaction(String id) async =>
      TransactionDto.fromJson(await _request('GET', 'transactions/$id'));

  Future<TransactionDto> updateTransaction(
    String id,
    TransactionUpdateRequest transaction,
  ) async => TransactionDto.fromJson(
    await _request('PATCH', 'transactions/$id', body: transaction.toJson()),
  );

  Future<AuthenticatedSessionDto> login(String email, String password) async {
    final result = AuthenticatedSessionDto.fromJson(
      await _request(
        'POST',
        'auth/login',
        body: PasswordLoginDto(
          method: 'password',
          email: email,
          password: password,
        ).toJson(),
      ),
    );
    _sessionRevision++;
    return result;
  }

  Future<ActionResultDto> logout() async {
    final result = ActionResultDto.fromJson(
      await _request('POST', 'auth/logout'),
    );
    _sessionRevision++;
    return result;
  }

  /// PATCH replaces preferences: send the complete existing object with the
  /// changed card, retaining theme, accent and ordered home widgets.
  Future<CurrentUserDto> updateCard(
    UserPreferencesDto preferences,
    TransactionCardPreferencesDto card,
  ) async => CurrentUserDto.fromJson(
    await _request(
      'PATCH',
      'users/me',
      body: UserUpdateDto(
        preferences: preferences.copyWith(transactionCard: card),
      ).toJson(),
    ),
  );

  /// Preferences are replaced by the server, so every caller sends all fields.
  Future<CurrentUserDto> updatePreferences(
    UserPreferencesDto preferences,
  ) async => CurrentUserDto.fromJson(
    await _request(
      'PATCH',
      'users/me',
      body: UserUpdateDto(preferences: preferences).toJson(),
    ),
  );

  Future<BudgetPageDto> budgets({String? cursor}) async =>
      BudgetPageDto.fromJson(
        await _request('GET', 'budgets', query: _pageQuery(cursor)),
      );

  Future<BudgetDto> budget(String id) async =>
      BudgetDto.fromJson(await _request('GET', 'budgets/$id'));

  Future<GoalPageDto> goals({String? cursor}) async => GoalPageDto.fromJson(
    await _request('GET', 'goals', query: _pageQuery(cursor)),
  );

  Future<GoalDto> goal(String id) async =>
      GoalDto.fromJson(await _request('GET', 'goals/$id'));

  Map<String, String> _pageQuery(String? cursor) => {
    'limit': '50',
    'cursor': ?cursor,
  };

  Future<AccountPageDto> accounts({
    String? cursor,
    bool includeArchived = true,
  }) async => AccountPageDto.fromJson(
    await _request(
      'GET',
      'accounts',
      query: {..._pageQuery(cursor), 'include_archived': '$includeArchived'},
    ),
  );
  Future<CategoryPageDto> categories({String? cursor}) async =>
      CategoryPageDto.fromJson(
        await _request('GET', 'categories', query: _pageQuery(cursor)),
      );
  Future<TagPageDto> tags({String? cursor}) async => TagPageDto.fromJson(
    await _request(
      'GET',
      'tags',
      query: {..._pageQuery(cursor), 'include_archived': 'true'},
    ),
  );
  Future<TransactionPageDto> transactions({
    String? budgetId,
    String? goalId,
    List<String> categoryIds = const [],
    String? dateFrom,
    String? dateTo,
    String? cursor,
    int limit = 50,
  }) async => TransactionPageDto.fromJson(
    await _request(
      'GET',
      'transactions',
      query: {
        ..._pageQuery(cursor),
        'limit': '$limit',
        'budget_id': ?budgetId,
        'goal_id': ?goalId,
        if (categoryIds.isNotEmpty) 'category_id': categoryIds,
        'date_from': ?dateFrom,
        'date_to': ?dateTo,
      },
    ),
  );
  Future<AccountDto> account(String id) async =>
      AccountDto.fromJson(await _request('GET', 'accounts/$id'));
  Future<CategoryDto> category(String id) async =>
      CategoryDto.fromJson(await _request('GET', 'categories/$id'));
  Future<TagDto> tag(String id) async =>
      TagDto.fromJson(await _request('GET', 'tags/$id'));

  Future<CashFlowRowPageDto> cashFlow({
    ReportQuery query = const ReportQuery(),
    String? cursor,
    int limit = 100,
  }) async => CashFlowRowPageDto.fromJson(
    await _request(
      'GET',
      'reports/cash-flow',
      query: query.toQuery(cursor: cursor, limit: limit),
    ),
  );

  Future<CategoryReportRowPageDto> categoryReport({
    ReportQuery query = const ReportQuery(),
    String? cursor,
    int limit = 100,
  }) async => CategoryReportRowPageDto.fromJson(
    await _request(
      'GET',
      'reports/categories',
      query: query.toQuery(cursor: cursor, limit: limit),
    ),
  );

  void close() => _client.close();

  Future<GoalDto> createGoal(GoalCreateDto goal) async =>
      GoalDto.fromJson(await _request('POST', 'goals', body: goal.toJson()));

  Future<BudgetDto> createBudget(BudgetCreateDto body) async =>
      BudgetDto.fromJson(
        await _request('POST', 'budgets', body: body.toJson()),
      );
}
