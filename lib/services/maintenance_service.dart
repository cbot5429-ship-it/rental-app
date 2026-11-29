import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_session.dart';

/// Maintenance request data access. Client-injected for testability.
class MaintenanceService {
  MaintenanceService(this._db);

  final SupabaseClient _db;

  Future<void> submitRequest({
    required String propertyId,
    required String ownerId,
    required String issue,
  }) async {
    final uid = AuthSession.idOrNull();
    if (uid == null) return;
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
