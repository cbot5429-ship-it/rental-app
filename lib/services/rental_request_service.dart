import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_session.dart';

/// Rental request data access. Client-injected for testability.
class RentalRequestService {
  RentalRequestService(this._db);

  final SupabaseClient _db;

  Future<void> submitRequest({
    required String propertyId,
    required String ownerId,
    required String message,
  }) async {
    final uid = AuthSession.idOrNull();
    if (uid == null) return;
    await _db.from('rental_requests').insert({
      'property_id': propertyId,
      'client_id': uid,
      'owner_id': ownerId,
      'message': message,
    });
  }

  Future<List<Map<String, dynamic>>> mySentRequests() async {
    final uid = AuthSession.idOrNull();
    if (uid == null) return const [];
    return await _db
        .from('rental_requests')
        .select('*, properties(title, images)')
        .eq('client_id', uid)
        .order('created_at', ascending: false);
  }

  Future<List<Map<String, dynamic>>> incomingRequests() async {
    final uid = AuthSession.idOrNull();
    if (uid == null) return const [];
    return await _db
        .from('rental_requests')
        .select(
          '*, properties(title), '
          'profiles!rental_requests_client_id_fkey(full_name)',
        )
        .eq('owner_id', uid)
        .order('created_at', ascending: false);
  }

  Future<void> updateStatus(String requestId, String newStatus) async {
    await _db
        .from('rental_requests')
        .update({'status': newStatus})
        .eq('id', requestId);
  }
}
