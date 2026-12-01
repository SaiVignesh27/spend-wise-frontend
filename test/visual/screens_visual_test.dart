import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spend_wise/core/network/api_client.dart';
import 'package:spend_wise/core/theme/app_theme.dart';
import 'package:spend_wise/core/utils/clock.dart';
import 'package:spend_wise/features/admin/admin_account_screen.dart';
import 'package:spend_wise/features/authentication/login_screen.dart';
import 'package:spend_wise/features/authentication/signup_screen.dart';
import 'package:spend_wise/features/home/home_screen.dart';
import 'package:spend_wise/features/notifications/notifications_screen.dart';

// Renders the main screens with fixture data and compares them with golden PNGs.
// Review the images after `flutter test test/visual --update-goldens`.

const _sdk = r'D:\Apps\flutter\bin\cache\artifacts\material_fonts';

Future<void> _loadFonts() async {
  // Real fonts, so screenshots show true text and icons instead of test placeholder boxes.
  final roboto = FontLoader('Roboto');
  for (final file in ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf', 'roboto-black.ttf']) {
    final bytes = File('$_sdk\\$file').readAsBytesSync();
    roboto.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.view(File('$_sdk\\materialicons-regular.otf').readAsBytesSync().buffer)));
  await roboto.load();
  await icons.load();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('login', (tester) async {
    await _pump(tester, const LoginScreen(), loggedIn: false);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/login.png'));
  });

  testWidgets('signup', (tester) async {
    await _pump(tester, const SignUpScreen(), loggedIn: false);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/signup.png'));
  });

  testWidgets('home dashboard', (tester) async {
    await _pump(tester, const HomeScreen());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/home_dashboard.png'));
  });

  testWidgets('activity expenses', (tester) async {
    await _pump(tester, const HomeScreen(initialIndex: 1));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/activity_expenses.png'));
  });

  testWidgets('activity insights', (tester) async {
    await _pump(tester, const HomeScreen(initialIndex: 1));
    await tester.tap(find.text('Insights'));
    await tester.pump(const Duration(milliseconds: 1200));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/activity_insights.png'));
  });

  testWidgets('budgets', (tester) async {
    await _pump(tester, const HomeScreen(initialIndex: 2));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/budgets.png'));
  });

  testWidgets('profile', (tester) async {
    await _pump(tester, const HomeScreen(initialIndex: 3));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/profile.png'));
  });

  testWidgets('notifications', (tester) async {
    await _pump(tester, const NotificationsScreen());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/notifications.png'));
  });

  testWidgets('admin overview', (tester) async {
    await _pump(tester, const HomeScreen(initialIndex: 0), admin: true);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/admin_overview.png'));
  });

  testWidgets('admin users', (tester) async {
    await _pump(tester, const HomeScreen(initialIndex: 1), admin: true);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/admin_users.png'));
  });

  testWidgets('admin account page', (tester) async {
    await _pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => openAdminAccount(context, _user('u1', 'Asha Rao', 'asha@example.com')),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      admin: true,
    );
    await tester.tap(find.text('open'));
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 800));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/admin_account.png'));
  });
}

Future<void> _pump(WidgetTester tester, Widget home, {bool loggedIn = true, bool admin = false}) async {
  tester.view.physicalSize = const Size(780, 1688); // 390 x 844 logical, a common phone
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      apiClientProvider.overrideWithValue(_FakeApi(loggedIn: loggedIn, admin: admin)),
      clockProvider.overrideWithValue(() => _referenceNow),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: home,
    ),
  ));
  await tester.pump(const Duration(milliseconds: 1000)); // sign-in splash, then data arrives
  await tester.pump(const Duration(milliseconds: 900)); // entrance animations settle
}

Map<String, dynamic> _user(String id, String name, String email, {String role = 'USER', String status = 'ACTIVE'}) =>
    {'id': id, 'fullName': name, 'email': email, 'role': role, 'status': status, 'createdAt': _iso(40)};

// Fixed reference time (the day the goldens were recorded, mid-afternoon) so greeting and dates are stable.
final _referenceNow = DateTime(2026, 12, 1, 14);

String _iso(int daysAgo) => _referenceNow.toUtc().subtract(Duration(days: daysAgo)).toIso8601String();

final _currentMonth = _referenceNow.toUtc();
String _monthKey(int monthsAgo) {
  final d = DateTime.utc(_currentMonth.year, _currentMonth.month - monthsAgo);
  return '${d.year}-${d.month.toString().padLeft(2, '0')}';
}

final _expenses = <Map<String, dynamic>>[
  {'id': 'e1', 'item': 'Groceries', 'amount': 1250, 'category': 'Food', 'paymentMethod': 'UPI', 'paymentPlatform': 'GOOGLE_PAY', 'transactionId': 'txn-1', 'expenseDateTime': _iso(0), 'notes': null},
  {'id': 'e2', 'item': 'Metro card', 'amount': 500, 'category': 'Transport', 'paymentMethod': 'CARD', 'paymentPlatform': null, 'transactionId': null, 'expenseDateTime': _iso(0), 'notes': null},
  {'id': 'e3', 'item': 'Electricity bill', 'amount': 2140, 'category': 'Utilities', 'paymentMethod': 'BANK_TRANSFER', 'paymentPlatform': null, 'transactionId': 'EB-88', 'expenseDateTime': _iso(1), 'notes': null},
  {'id': 'e4', 'item': 'Dinner', 'amount': 1800, 'category': 'Dining', 'paymentMethod': 'UPI', 'paymentPlatform': 'PHONEPE', 'transactionId': null, 'expenseDateTime': _iso(2), 'notes': 'Team dinner'},
  {'id': 'e5', 'item': 'Pharmacy', 'amount': 640, 'category': 'Health', 'paymentMethod': 'CASH', 'paymentPlatform': null, 'transactionId': null, 'expenseDateTime': _iso(6), 'notes': null},
];

final _budgets = <Map<String, dynamic>>[
  {'id': 'b1', 'name': 'Monthly total', 'category': null, 'budgetMonth': '${_monthKey(0)}-01', 'amount': 60000, 'spent': 42310.5, 'percentage': 70.5, 'alertPercentage': 80},
  {'id': 'b2', 'name': 'Food', 'category': 'Food', 'budgetMonth': '${_monthKey(0)}-01', 'amount': 8000, 'spent': 8600, 'percentage': 107.5, 'alertPercentage': 80},
  {'id': 'b3', 'name': 'Dining', 'category': 'Dining', 'budgetMonth': '${_monthKey(0)}-01', 'amount': 4000, 'spent': 2900, 'percentage': 72.5, 'alertPercentage': 80},
];

final _trend = [for (var i = 5; i >= 0; i--) {'month': _monthKey(i), 'amount': 28000 + i * 3100 + (i.isEven ? 1500 : -900)}];
final _categories = [
  {'category': 'Food', 'amount': 15800},
  {'category': 'Utilities', 'amount': 9400},
  {'category': 'Dining', 'amount': 6200},
  {'category': 'Transport', 'amount': 3100},
  {'category': 'Health', 'amount': 1900},
];

class _FakeApi extends ApiClient {
  _FakeApi({required this.loggedIn, required this.admin});

  final bool loggedIn;
  final bool admin;

  Map<String, dynamic> get _me => admin
      ? _user('admin', 'Priya Admin', 'admin@spendwise.app', role: 'ADMIN')
      : _user('me', 'Arjun Mehta', 'arjun@spendwise.app');

  @override
  Future<String?> readAccessToken() async => loggedIn ? 'token' : null;

  @override
  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? queryParameters}) async {
    if (path == '/auth/me') return _me;
    if (path == '/users/me/dashboard') {
      return {
        'month': '${_monthKey(0)}-01',
        'monthlyIncome': 85000,
        'monthSpend': 42310.5,
        'netBalance': 42689.5,
        'monthlyBudget': 60000,
        'recentExpenses': _expenses.take(3).toList(),
      };
    }
    if (path == '/admin/dashboard') {
      return {
        'activeAccountsLast30Days': 12,
        'newAccountsThisMonth': 3,
        'monthlyBudgetsTracked': 9,
        'budgetsAtRisk': 2,
        'budgetsOverLimit': 1,
        'averageBudgetUtilization': 64.5,
        'spendingTrend': _trend,
        'categoryBreakdown': _categories,
        'topSpenders': [
          {'userId': 'u1', 'fullName': 'Asha Rao', 'email': 'asha@example.com', 'amount': 18200},
          {'userId': 'u2', 'fullName': 'Vikram Shah', 'email': 'vikram@example.com', 'amount': 15400},
        ],
        'recentActivity': [
          {..._expenses.first, 'userId': 'u1', 'userFullName': 'Asha Rao', 'userEmail': 'asha@example.com'},
        ],
      };
    }
    if (path.startsWith('/admin/users/') && path.endsWith('/overview')) {
      return {
        'user': _user('u1', 'Asha Rao', 'asha@example.com'),
        'month': '${_monthKey(0)}-01',
        'monthSpend': 12450,
        'monthlyBudget': 60000,
        'budgets': _budgets,
        'recentExpenses': [
          for (final e in _expenses) {...e, 'userId': 'u1', 'userFullName': 'Asha Rao', 'userEmail': 'asha@example.com'},
        ],
      };
    }
    if (path == '/users/me/analytics' || (path.startsWith('/admin/users/') && path.endsWith('/analytics'))) {
      return {'monthlyTrend': _trend, 'categoryBreakdown': _categories};
    }
    return {};
  }

  @override
  Future<List<dynamic>> getList(String path, {Map<String, dynamic>? queryParameters}) async {
    if (path == '/users/me/expenses' || path.endsWith('/expenses')) return _expenses;
    if (path == '/users/me/budgets') return _budgets;
    if (path == '/users/me/budgets/alerts') {
      return [
        {'id': 'a1', 'budgetId': 'b2', 'budgetName': 'Food', 'thresholdPercentage': 100, 'spentAmount': 8600, 'createdAt': _iso(0), 'readAt': null},
        {'id': 'a2', 'budgetId': 'b1', 'budgetName': 'Monthly total', 'thresholdPercentage': 80, 'spentAmount': 48200, 'createdAt': _iso(3), 'readAt': _iso(2)},
      ];
    }
    if (path == '/users/me/salaries') {
      return [
        {'id': 's1', 'grossSalary': 98000, 'takeHomeSalary': 85000, 'effectiveFrom': '2026-04-01'},
      ];
    }
    if (path == '/admin/users') {
      return [
        _user('u1', 'Asha Rao', 'asha@example.com'),
        _user('u2', 'Vikram Shah', 'vikram@example.com', status: 'INACTIVE'),
        _user('u3', 'Meera Iyer', 'meera@example.com'),
      ];
    }
    return [];
  }
}
