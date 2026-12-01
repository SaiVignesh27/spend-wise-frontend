import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import 'package:decimal/decimal.dart';

final _currency = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
final _dateFormat = DateFormat('d MMM yyyy');

String formatMoney(Object? value) {
  final amount =
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
  return _currency.format(amount);
}

String formatDate(Object? value) {
  if (value == null) return '—';
  final date = DateTime.tryParse('$value');
  if (date == null) return '$value';
  return _dateFormat.format(date.toLocal());
}

/// Lenient number read for API JSON: numbers pass through, numeric strings parse, anything else is 0.
double parseNumber(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

/// Keeps only the map entries of a JSON list, copied to `Map<String, dynamic>`; non-lists give [].
List<Map<String, dynamic>> parseMaps(dynamic value) {
  if (value is! List) return [];
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

String apiError(Object error) {
  if (error is DioException) {
    final response = error.response?.data;
    if (response is Map) {
      final message =
          response['message'] ?? response['detail'] ?? response['error'];
      if (message != null && message.toString().isNotEmpty) {
        return message.toString();
      }
    }
    if (error.response == null) {
      return 'Could not reach SpendWise. Check your connection and try again.';
    }
  }
  if (error is Exception) {
    final text = error.toString();
    final message = RegExp(r'"message"\s*:\s*"([^"]+)"').firstMatch(text);
    if (message != null) return message.group(1)!;
  }
  return 'Something went wrong. Please try again.';
}

String? validatePasswordPolicy(String? value) {
  final password = value ?? '';
  if (password.length < 8) {
    return 'Use at least 8 characters';
  }
  if (password.length > 72) {
    return 'Use no more than 72 characters';
  }
  if (!RegExp(r'[A-Z]').hasMatch(password)) {
    return 'Add at least one uppercase letter';
  }
  if (!RegExp(r'[a-z]').hasMatch(password)) {
    return 'Add at least one lowercase letter';
  }
  if (!RegExp(r'\d').hasMatch(password)) {
    return 'Add at least one number';
  }
  if (!RegExp(r'[^A-Za-z0-9\s]').hasMatch(password)) {
    return 'Add at least one special character';
  }
  return null;
}

Decimal? parseMoneyInput(String? value) {
  final normalized = value?.trim() ?? '';
  if (!RegExp(r'^\d{1,10}(?:\.\d{1,2})?$').hasMatch(normalized)) {
    return null;
  }
  try {
    return Decimal.parse(normalized);
  } on FormatException {
    return null;
  }
}

String? validateMoney(String? value, {bool allowZero = false}) {
  final amount = parseMoneyInput(value);
  if (amount == null) return 'Enter a valid amount (up to 2 decimal places)';
  if (allowZero ? amount < Decimal.zero : amount <= Decimal.zero) {
    return allowZero
        ? 'Amount cannot be negative'
        : 'Amount must be greater than zero';
  }
  return null;
}

Decimal? tryParseDecimal(String? value) {
  try {
    return Decimal.parse(value ?? '');
  } on FormatException {
    return null;
  }
}
