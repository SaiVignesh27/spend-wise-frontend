import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spend_wise/core/utils/formatters.dart';
import 'package:spend_wise/core/widgets/preserving_tab_stack.dart';
import 'package:spend_wise/core/widgets/app_dropdown_field.dart';
import 'package:spend_wise/features/expenses/expense_details_sheet.dart';

void main() {
  test('formats currency using the Indian locale', () {
    expect(formatMoney(1234.5), '₹1,234.50');
  });

  test('rejects money values with more than two decimal places', () {
    expect(validateMoney('12.34'), isNull);
    expect(validateMoney('12.345'), isNotNull);
    expect(validateMoney('-1'), isNotNull);
  });

  test('password policy requires upper, lower, digit, special, and eight chars',
      () {
    expect(validatePasswordPolicy('Ab1!cdef'), isNull);
    expect(validatePasswordPolicy('Ab1!cde'), contains('8 characters'));
    expect(validatePasswordPolicy('ab1!cdef'), contains('uppercase'));
    expect(validatePasswordPolicy('AB1!CDEF'), contains('lowercase'));
    expect(validatePasswordPolicy('Abc!defg'), contains('number'));
    expect(validatePasswordPolicy('Ab12cdef'), contains('special'));
    expect(validatePasswordPolicy('Ab1 cdef'), contains('special'));
  });

  testWidgets('keeps only the selected tab visible', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PreservingTabStack(
          index: 0,
          children: [Text('Previous page'), Text('Next page')],
        ),
      ),
    );

    expect(find.text('Previous page'), findsOneWidget);
    expect(find.text('Next page'), findsNothing);

    await tester.pumpWidget(
      const MaterialApp(
        home: PreservingTabStack(
          index: 1,
          children: [Text('Previous page'), Text('Next page')],
        ),
      ),
    );

    expect(find.text('Previous page'), findsNothing);
    expect(find.text('Next page'), findsOneWidget);
  });

  testWidgets('common dropdown opens bounded options and reports selection',
      (tester) async {
    String selected = 'CASH';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) => SizedBox(
                width: 280,
                child: AppDropdownField<String>(
                  label: 'Payment method',
                  value: selected,
                  items: const [
                    DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                    DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                  ],
                  onChanged: (value) => setState(() => selected = value!),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('UPI').last);
    await tester.pumpAndSettle();
    expect(selected, 'UPI');
  });

  testWidgets('expense details are read-only and offer edit, not delete',
      (tester) async {
    var editRequested = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showExpenseDetailsSheet(
                context,
                expense: const {
                  'id': 'expense-1',
                  'item': 'Groceries',
                  'amount': 1250,
                  'category': 'Food',
                  'paymentMethod': 'UPI',
                  'paymentPlatform': 'GOOGLE_PAY',
                  'transactionId': 'txn-123',
                  'expenseDateTime': '2026-11-24T10:00:00Z',
                  'notes': 'Weekly shopping',
                },
                onEdit: () async {
                  editRequested = true;
                },
              ),
              child: const Text('Open details'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open details'));
    await tester.pumpAndSettle();

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('UPI · GOOGLE PAY'), findsOneWidget);
    expect(find.text('txn-123'), findsOneWidget);
    expect(find.text('Weekly shopping'), findsOneWidget);
    expect(find.text('Edit expense'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);

    await tester.ensureVisible(find.text('Edit expense'));
    await tester.tap(find.text('Edit expense'));
    await tester.pumpAndSettle();
    expect(editRequested, isTrue);
  });
}
