import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_session.dart';

/// Thrown when a non-tenant tries to submit a maintenance request.
class MaintenanceNotAllowed implements Exception {
  const MaintenanceNotAllowed(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Maintenance request data access. Client-injected for testability.
class MaintenanceService {
  MaintenanceService(this._db);

  final SupabaseClient _db;

  /// Whether the current user is a tenant of [propertyId] (has an approved
  /// rental request for a rent listing). Used to gate maintenance requests.
  Future<bool> isTenant(String propertyId) async {
    final uid = AuthSession.idOrNull();
    if (uid == null) return false;
    try {
      final row = await _db
          .from('rental_requests')
          .select('id')
          .eq('property_id', propertyId)
          .eq('client_id', uid)
          .eq('status', 'approved')
          .limit(1)
          .maybeSingle();
      if (row == null) return false;
      final prop = await _db
          .from('properties')
          .select('listing_type')
          .eq('id', propertyId)
          .maybeSingle();
      return prop?['listing_type'] == 'rent';
    } catch (_) {
      return false;
    }
  }

  Future<void> submitRequest({
    required String propertyId,
    required String ownerId,
    required String issue,
  }) async {
    final uid = AuthSession.idOrNull();
    if (uid == null) throw Exception('Not signed in');
    final tenant = await isTenant(propertyId);
    if (!tenant) {
      throw const MaintenanceNotAllowed(
        'Only current tenants can request maintenance',
      );
    }
    await _db.from('maintenance_requests').insert({
      'property_id': propertyId,
      'client_id': uid,
      'owner_id': ownerId,
      'issue': issue,
    });
  }

  Future<List<Map<String, dynamic>>> getOwnerRequests() async {
    final uid = AuthSession.idOrNull();
    if (uid == null) return const [];
    return await _db
        .from('maintenance_requests')
        .select(
          '*, properties(title), '
          'profiles!maintenance_requests_client_id_fkey(full_name)',
        )
        .eq('owner_id', uid)
        .order('created_at', ascending: false);
  }

  Future<void> resolveRequest(String requestId) async {
    await _db
        .from('maintenance_requests')
        .update({'status': 'resolved'})
        .eq('id', requestId);
  }
}
