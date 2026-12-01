import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Wall clock for time-dependent UI text. Tests override it to pin the time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
