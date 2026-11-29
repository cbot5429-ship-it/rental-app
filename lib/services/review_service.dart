import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_session.dart';

/// Property review data access. Client-injected for testability.
class ReviewService {
  ReviewService(this._db);

  final SupabaseClient _db;

  Future<List<Map<String, dynamic>>> fetch(String propertyId) async {
    return await _db
        .from('reviews')
        .select('*, profiles(full_name, avatar_url)')
        .eq('property_id', propertyId)
        .order('created_at', ascending: false);
  }

  Future<Map<String, dynamic>?> summary(String propertyId) async {
    return await _db
        .from('property_ratings')
        .select()
        .eq('property_id', propertyId)
        .maybeSingle();
  }

  Future<void> submit({
    required String propertyId,
    required int rating,
    String? comment,
  }) async {
    final uid = AuthSession.idOrNull();
    if (uid == null) return;
    await _db.from('reviews').upsert({
      'property_id': propertyId,
      'reviewer_id': uid,
      'rating': rating,
      'comment': comment,
    }, onConflict: 'property_id,reviewer_id');
  }
}
