import 'package:flutter_test/flutter_test.dart';
import 'package:spend_wise/core/utils/formatters.dart';

void main() {
  test('parseNumber reads numbers, numeric strings and falls back to 0', () {
    expect(parseNumber(12), 12.0);
    expect(parseNumber(2.5), 2.5);
    expect(parseNumber('7.25'), 7.25);
    expect(parseNumber('abc'), 0);
    expect(parseNumber(null), 0);
  });

  test('parseMaps keeps only map entries and returns [] for non-lists', () {
    expect(parseMaps(null), isEmpty);
    expect(parseMaps('nope'), isEmpty);
    expect(
      parseMaps([
        {'a': 1},
        'skip',
        null,
        {'b': 2},
      ]),
      [
        {'a': 1},
        {'b': 2},
      ],
    );
  });
}
