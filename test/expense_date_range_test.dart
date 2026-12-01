import 'package:flutter_test/flutter_test.dart';
import 'package:spend_wise/core/network/app_providers.dart';

void main() {
  test('date range sends whole local days, ending at the start of the day after', () {
    final range = ExpenseDateRange(DateTime(2026, 11, 1), DateTime(2026, 11, 30));

    expect(range.query, {
      'from': DateTime(2026, 11, 1).toUtc().toIso8601String(),
      'to': DateTime(2026, 12, 1).toUtc().toIso8601String(),
    });
  });

  test('ranges with the same days are equal', () {
    expect(
      ExpenseDateRange(DateTime(2026, 11, 1), DateTime(2026, 11, 2)),
      ExpenseDateRange(DateTime(2026, 11, 1), DateTime(2026, 11, 2)),
    );
  });
}
