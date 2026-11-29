import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/services/property_query_service.dart';

void main() {
  group('sanitizeSearchTerm', () {
    test('keeps ordinary search input intact', () {
      expect(sanitizeSearchTerm('  Koramangala  '), 'Koramangala');
      expect(sanitizeSearchTerm('560034'), '560034');
    });

    test('removes PostgREST filter syntax and ilike wildcards', () {
      // A comma would split the `.or()` expression and let the rest of the
      // string be interpreted as an extra filter. Parentheses, dots and
      // backslashes are also reserved; % and _ are ilike wildcards.
      expect(
        sanitizeSearchTerm("india,or(is_available.eq.false)%_\\"),
        'indiaorisavailable.eq.false',
      );
    });

    test('returns an empty string when nothing safe remains', () {
      expect(sanitizeSearchTerm('%_,()\\'), isEmpty);
    });
  });
}
