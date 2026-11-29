import 'package:intl/intl.dart';

final NumberFormat _inr = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);
final NumberFormat _grouped = NumberFormat.decimalPatternDigits(
  locale: 'en_IN',
  decimalDigits: 0,
);

/// Formats an amount using Indian digit grouping, e.g. `₹12,50,000`.
///
/// Pass [withSymbol]: false for places where the unit is already spoken in a
/// semantics label.
String formatINR(num amount, {bool withSymbol = true}) =>
    withSymbol ? _inr.format(amount) : _grouped.format(amount);
