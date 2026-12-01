import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spend_wise/core/network/api_client.dart';
import 'package:spend_wise/core/network/app_providers.dart';
import 'package:spend_wise/features/expenses/expense_screen.dart';

void main() {
  testWidgets('tapping save twice quickly posts the expense once',
      (tester) async {
    final api = _RecordingApiClient();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          expensesProvider.overrideWith((ref) async => <dynamic>[]),
        ],
        child: const MaterialApp(home: Scaffold(body: ExpenseForm())),
      ),
    );
    await tester.pump();

    await tester.enterText(
        find.widgetWithText(TextFormField, 'What did you spend on?'), 'Coffee');
    await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '250');

    final save = find.widgetWithText(FilledButton, 'Save expense');
    await tester.tap(save);
    await tester.tap(save, warnIfMissed: false);
    await tester.pump();

    expect(api.postCount, 1);
  });

  testWidgets('a failed delete shows the server error in a SnackBar',
      (tester) async {
    final api = _RecordingApiClient(deleteError: 'Expense is locked');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          expensesProvider.overrideWith((ref) async => <dynamic>[_expense]),
        ],
        child: const MaterialApp(home: Scaffold(body: ExpenseScreen())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(api.deleteCount, 1);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Expense is locked'), findsOneWidget);
  });
}

const _expense = <String, dynamic>{
  'id': 'e1',
  'item': 'Coffee',
  'amount': 250,
  'category': 'Food',
  'paymentMethod': 'CASH',
  'expenseDateTime': '2026-11-30T10:00:00Z',
};

/// Counts writes and never completes a save, so a second tap would be a real second post.
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient({this.deleteError});

  final String? deleteError;
  int postCount = 0;
  int deleteCount = 0;

  @override
  Future<Map<String, dynamic>> post(String path,
      {Object? data, Options? options}) {
    postCount++;
    return Completer<Map<String, dynamic>>().future;
  }

  // The duplicate check reads the unfiltered history; no duplicates in these tests.
  @override
  Future<List<dynamic>> getList(String path,
          {Map<String, dynamic>? queryParameters}) async =>
      <dynamic>[];

  @override
  Future<void> delete(String path) async {
    deleteCount++;
    final request = RequestOptions(path: path);
    throw DioException(
      requestOptions: request,
      response: Response(
        requestOptions: request,
        statusCode: 409,
        data: {'message': deleteError ?? 'Delete failed'},
      ),
    );
  }
}
