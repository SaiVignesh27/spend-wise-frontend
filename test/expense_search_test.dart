import 'package:flutter_test/flutter_test.dart';
import 'package:spend_wise/core/network/app_providers.dart';

void main() {
  test('trims the search and sends it as q', () {
    expect(expenseQuery(null, 'Food '), {'q': 'Food'});
  });

  test('omits q when the search is blank', () {
    expect(expenseQuery(null, ''), isNull);
    expect(expenseQuery(null, '   '), isNull);
  });

  test('keeps the date range alongside q', () {
    final range = ExpenseDateRange(DateTime(2026, 11, 1), DateTime(2026, 11, 30));
    final query = expenseQuery(range, ' tea ')!;
    expect(query['q'], 'tea');
    expect(query['from'], isNotNull);
    expect(query['to'], isNotNull);
  });

  test('clamps q to 100 characters', () {
    final query = expenseQuery(null, 'a' * 150)!;
    expect((query['q'] as String).length, 100);
  });
}
