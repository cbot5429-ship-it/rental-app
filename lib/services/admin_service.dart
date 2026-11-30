import 'package:supabase_flutter/supabase_flutter.dart';

int _asInt(Object? value) =>
    value is num ? value.round() : int.tryParse(value.toString()) ?? 0;

double _asDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse(value.toString()) ?? 0;

/// A single label/value bucket from a dashboard breakdown chart.
class AdminBreakdown {
  const AdminBreakdown(this.label, this.value);

  final String label;
  final int value;

  static List<AdminBreakdown> fromJson(Object? value) {
    final rows = value as List? ?? const <Object?>[];
    return [
      for (final row in rows)
        if (row is Map)
          AdminBreakdown(
            (row['label'] ?? 'Other').toString(),
            _asInt(row['value']),
          ),
    ];
  }
}

/// Counts and breakdowns shown on the admin overview screen.
class AdminOverview {
  const AdminOverview({
    required this.profiles,
    required this.admins,
    required this.properties,
    required this.availableProperties,
    required this.unavailableProperties,
    required this.featuredProperties,
    required this.reports,
    required this.pendingRequests,
    required this.maintenanceRequests,
    required this.reviews,
    required this.messages,
    required this.averageRating,
    required this.propertiesByCity,
    required this.propertiesByType,
    required this.requestStatus,
  });

  final int profiles;
  final int admins;
  final int properties;
  final int availableProperties;
  final int unavailableProperties;
  final int featuredProperties;
  final int reports;
  final int pendingRequests;
  final int maintenanceRequests;
  final int reviews;
  final int messages;
  final double averageRating;
  final List<AdminBreakdown> propertiesByCity;
  final List<AdminBreakdown> propertiesByType;
  final List<AdminBreakdown> requestStatus;

  factory AdminOverview.fromJson(Map<String, dynamic> json) {
    return AdminOverview(
      profiles: _asInt(json['profiles']),
      admins: _asInt(json['admins']),
      properties: _asInt(json['properties']),
      availableProperties: _asInt(json['available_properties']),
      unavailableProperties: _asInt(json['unavailable_properties']),
      featuredProperties: _asInt(json['featured_properties']),
      reports: _asInt(json['reports']),
      pendingRequests: _asInt(json['pending_requests']),
      maintenanceRequests: _asInt(json['maintenance_requests']),
      reviews: _asInt(json['reviews']),
      messages: _asInt(json['messages']),
      averageRating: _asDouble(json['average_rating']),
      propertiesByCity: AdminBreakdown.fromJson(json['properties_by_city']),
      propertiesByType: AdminBreakdown.fromJson(json['properties_by_type']),
      requestStatus: AdminBreakdown.fromJson(json['request_status']),
    );
  }
}

/// A reported listing ready for admin moderation.
class AdminReport {
  const AdminReport({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.reporterId,
    required this.reporterName,
    required this.reason,
    required this.createdAt,
  });

  final String id;
  final String propertyId;
  final String propertyTitle;
  final String reporterId;
  final String reporterName;
  final String reason;
  final DateTime? createdAt;

  factory AdminReport.fromJson(Map<String, dynamic> json) {
    return AdminReport(
      id: json['id']?.toString() ?? '',
      propertyId: json['property_id']?.toString() ?? '',
      propertyTitle: json['property_title']?.toString() ?? 'Deleted listing',
      reporterId: json['reporter_id']?.toString() ?? '',
      reporterName: json['reporter_name']?.toString() ?? 'Unknown',
      reason: json['reason']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

/// All admin data access goes through server-side RPCs so the client never
/// relies on a user-editable `is_admin` flag to authorise a query.
class AdminService {
  AdminService(this._client);

  final SupabaseClient _client;

  Future<AdminOverview> overview() async {
    final result = await _client.rpc('admin_dashboard_overview');
    return AdminOverview.fromJson(Map<String, dynamic>.from(result as Map));
  }

  Future<List<AdminReport>> reports() async {
    final result = await _client.rpc('admin_reports');
    final list = result as List? ?? const [];
    return list
        .whereType<Map>()
        .map((row) => AdminReport.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<bool> dismissReport(String reportId) async {
    final result = await _client.rpc(
      'admin_dismiss_report',
      params: {'p_report_id': reportId},
    );
    return result == true;
  }

  Future<bool> deleteListingForReport(String reportId) async {
    final result = await _client.rpc(
      'admin_delete_listing',
      params: {'p_report_id': reportId},
    );
    return result == true;
  }
}
