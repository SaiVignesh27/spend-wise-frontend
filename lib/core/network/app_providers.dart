import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'api_client.dart';

final dashboardProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  return ref.read(apiClientProvider).get('/users/me/dashboard');
});

final adminDashboardProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  return ref.read(apiClientProvider).get('/admin/dashboard');
});

/// Loads every account by reading pages of 200 (the server's maximum) until a short page comes back.
final adminUsersProvider = FutureProvider.autoDispose<List<dynamic>>((ref) async {
  const pageSize = 200;
  const maxPages = 50; // safety stop: 10,000 accounts
  final api = ref.read(apiClientProvider);
  final all = <dynamic>[];
  for (var page = 0; page < maxPages; page++) {
    final rows = await api.getList('/admin/users',
        queryParameters: {'page': page, 'size': pageSize});
    all.addAll(rows);
    if (rows.length < pageSize) break;
  }
  return all;
});

final adminAnalyticsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, (String, String?, String?)>((ref, filters) {
  final query = <String, dynamic>{
    if (filters.$2 != null) 'paymentMethod': filters.$2,
    if (filters.$3 != null) 'paymentPlatform': filters.$3,
  };
  return ref.read(apiClientProvider).get(
        '/admin/users/${filters.$1}/analytics',
        queryParameters: query,
      );
});

/// A calendar-day filter for expense lists. Both days are inclusive and local.
class ExpenseDateRange {
  const ExpenseDateRange(this.first, this.last);

  final DateTime first;
  final DateTime last;

  /// Sent to the API as `from` (start of the first day) and `to` (start of the day after the last).
  Map<String, String> get query => {
        'from': DateTime(first.year, first.month, first.day).toUtc().toIso8601String(),
        'to': DateTime(last.year, last.month, last.day + 1).toUtc().toIso8601String(),
      };

  @override
  bool operator ==(Object other) =>
      other is ExpenseDateRange && other.first == first && other.last == last;

  @override
  int get hashCode => Object.hash(first, last);
}

/// Date filter for the signed-in user's expenses. Null means all dates.
final expenseDateRangeProvider =
    StateProvider.autoDispose<ExpenseDateRange?>((ref) => null);

/// Date filter for the admin's view of another account's expenses. Null means all dates.
final adminExpenseDateRangeProvider =
    StateProvider.autoDispose<ExpenseDateRange?>((ref) => null);

/// Search text for the signed-in user's expenses. Empty means no search.
final expenseSearchProvider = StateProvider.autoDispose<String>((ref) => '');

/// Query parameters for GET /users/me/expenses. Null when there are none to send.
Map<String, dynamic>? expenseQuery(ExpenseDateRange? range, String search) {
  final q = search.trim();
  final query = <String, dynamic>{
    ...?range?.query,
    // The API caps `q` at 100 characters; clamp so a long search never gets a 400.
    if (q.isNotEmpty) 'q': q.length > 100 ? q.substring(0, 100) : q,
  };
  return query.isEmpty ? null : query;
}

final expensesProvider = FutureProvider.autoDispose<List<dynamic>>((ref) {
  final range = ref.watch(expenseDateRangeProvider);
  final search = ref.watch(expenseSearchProvider);
  return ref.read(apiClientProvider).getList(
        '/users/me/expenses',
        queryParameters: expenseQuery(range, search),
      );
});

/// One request for an account's profile, this month's spend, budgets and latest expenses.
final adminAccountOverviewProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, userId) {
  return ref.read(apiClientProvider).get('/admin/users/$userId/overview');
});

final adminUserExpensesProvider =
    FutureProvider.autoDispose.family<List<dynamic>, String>((ref, userId) {
  final range = ref.watch(adminExpenseDateRangeProvider);
  return ref.read(apiClientProvider).getList(
        '/admin/users/$userId/expenses',
        queryParameters: range?.query,
      );
});

final budgetsProvider = FutureProvider.autoDispose<List<dynamic>>((ref) {
  final month = DateTime.now();
  final first = DateTime.utc(month.year, month.month);
  return ref.read(apiClientProvider).getList(
    '/users/me/budgets',
    queryParameters: {'month': first.toIso8601String().substring(0, 10)},
  );
});

final budgetAlertsProvider = FutureProvider.autoDispose<List<dynamic>>((ref) {
  return ref.read(apiClientProvider).getList('/users/me/budgets/alerts');
});

int countUnreadNotifications(Iterable<Object?> items) =>
    items.whereType<Map>().where((item) => item['readAt'] == null).length;

final unreadNotificationCountProvider = Provider.autoDispose<int>((ref) {
  return ref.watch(budgetAlertsProvider).maybeWhen(
        data: countUnreadNotifications,
        orElse: () => 0,
      );
});

final analyticsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, (String?, String?)>((ref, filters) {
  final query = <String, dynamic>{
    if (filters.$1 != null) 'paymentMethod': filters.$1,
    if (filters.$2 != null) 'paymentPlatform': filters.$2,
  };
  return ref.read(apiClientProvider).get(
        '/users/me/analytics',
        queryParameters: query,
      );
});

final salariesProvider = FutureProvider.autoDispose<List<dynamic>>((ref) {
  return ref.read(apiClientProvider).getList('/users/me/salaries');
});
