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

final adminUsersProvider = FutureProvider.autoDispose<List<dynamic>>((ref) {
  return ref.read(apiClientProvider).getList('/admin/users');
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

final expensesProvider = FutureProvider.autoDispose<List<dynamic>>((ref) {
  return ref.read(apiClientProvider).getList('/users/me/expenses');
});

/// One request for an account's profile, this month's spend, budgets and latest expenses.
final adminAccountOverviewProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, userId) {
  return ref.read(apiClientProvider).get('/admin/users/$userId/overview');
});

final adminUserExpensesProvider =
    FutureProvider.autoDispose.family<List<dynamic>, String>((ref, userId) {
  return ref.read(apiClientProvider).getList('/admin/users/$userId/expenses');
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
