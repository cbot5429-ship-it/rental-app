import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/services/admin_service.dart';

void main() {
  group('AdminService models', () {
    test('AdminOverview parses counts and breakdowns from RPC JSON', () {
      final overview = AdminOverview.fromJson({
        'profiles': '4',
        'admins': 1,
        'properties': 26,
        'available_properties': 24,
        'unavailable_properties': 2,
        'featured_properties': 3,
        'reports': 2,
        'pending_requests': 1,
        'maintenance_requests': 0,
        'reviews': 5,
        'messages': 8,
        'average_rating': 4.5,
        'properties_by_city': [
          {'label': 'Bangalore', 'value': 9},
          {'label': 'Mumbai', 'value': 4},
        ],
        'properties_by_type': [
          {'label': 'rent', 'value': 19},
        ],
        'request_status': [],
      });

      expect(overview.profiles, 4);
      expect(overview.properties, 26);
      expect(overview.unavailableProperties, 2);
      expect(overview.averageRating, 4.5);
      expect(overview.propertiesByCity.first.label, 'Bangalore');
      expect(overview.propertiesByCity.first.value, 9);
      expect(overview.requestStatus, isEmpty);
    });

    test('AdminReport tolerates missing optional fields', () {
      final report = AdminReport.fromJson({
        'id': 'report-1',
        'property_id': 'property-1',
        'property_title': null,
        'reporter_name': null,
        'reason': 'Fake listing',
        'created_at': '2026-11-29T10:30:00Z',
      });

      expect(report.id, 'report-1');
      expect(report.propertyTitle, 'Deleted listing');
      expect(report.reporterName, 'Unknown');
      expect(report.createdAt?.toUtc().hour, 10);
    });
  });
}
