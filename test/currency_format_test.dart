import 'package:flutter_application_1/utils/currency_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatINR', () {
    test('uses Indian digit grouping', () {
      expect(formatINR(1250000), '₹12,50,000');
    });

    test('formats small amounts', () {
      expect(formatINR(2500), '₹2,500');
    });

    test('rounds fractional rupees to whole rupees', () {
      expect(formatINR(2500.6), '₹2,501');
    });

    test('can omit the symbol for spoken labels', () {
      expect(formatINR(1250000, withSymbol: false), '12,50,000');
    });
  });
}
