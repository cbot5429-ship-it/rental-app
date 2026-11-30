import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_session.dart';

/// Favorites data access. The client is injected so tests can supply a fake.
class FavoriteService {
  FavoriteService(this._db);

  final SupabaseClient _db;

  Future<bool> isFavorite(String propertyId) async {
    final uid = AuthSession.idOrNull();
    if (uid == null) return false;
    final row = await _db
        .from('favorites')
        .select('property_id')
        .eq('user_id', uid)
        .eq('property_id', propertyId)
        .maybeSingle();
    return row != null;
  }

  Future<void> toggle(String propertyId) async {
    final uid = AuthSession.idOrNull();
    if (uid == null) return;
    if (await isFavorite(propertyId)) {
      await _db
          .from('favorites')
          .delete()
          .eq('user_id', uid)
          .eq('property_id', propertyId);
    } else {
      await _db.from('favorites').insert({
        'user_id': uid,
        'property_id': propertyId,
      });
    }
  }

  Future<List<Map<String, dynamic>>> myFavorites() async {
    final uid = AuthSession.idOrNull();
    if (uid == null) return const [];
    final rows = await _db
        .from('favorites')
        .select('created_at, properties(*)')
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    return rows
        .map((r) => r['properties'])
        .whereType<Map<String, dynamic>>()
        .toList();
  }
}
