import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_session.dart';

/// Conversation and message data access. Client-injected for testability.
class MessageService {
  MessageService(this._db);

  final SupabaseClient _db;

  /// Finds an existing conversation or creates a new one.
  Future<String> getOrCreateConversation({
    required String propertyId,
    required String ownerId,
  }) async {
    final uid = AuthSession.idOrNull();
    if (uid == null) throw const SessionExpiredException();

    final existing = await _db
        .from('conversations')
        .select('id')
        .eq('property_id', propertyId)
        .eq('client_id', uid)
        .eq('owner_id', ownerId)
        .maybeSingle();

    if (existing != null && existing['id'] != null) {
      return existing['id'].toString();
    }

    final created = await _db
        .from('conversations')
        .insert({
          'property_id': propertyId,
          'client_id': uid,
          'owner_id': ownerId,
        })
        .select('id')
        .single();

    if (created['id'] == null) {
      throw StateError('Conversation was created but no id was returned');
    }
    return created['id'].toString();
  }

  /// All conversations involving the signed-in user.
  Future<List<Map<String, dynamic>>> myConversations() async {
    final uid = AuthSession.idOrNull();
    if (uid == null) return const [];
    return await _db
        .from('conversations')
        .select(
          'id, property_id, client_id, owner_id, created_at, '
          'properties(title, images), '
          'client:profiles!conversations_client_id_fkey(full_name), '
          'owner:profiles!conversations_owner_id_fkey(full_name)',
        )
        .or('client_id.eq.$uid,owner_id.eq.$uid')
        .order('created_at', ascending: false);
  }

  /// Live message feed for one conversation, ordered by the UI.
  Stream<List<Map<String, dynamic>>> messages(String convoId) {
    return _db
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', convoId);
  }

  Future<void> send(String convoId, String text) async {
    final uid = AuthSession.idOrNull();
    if (uid == null) throw const SessionExpiredException();
    await _db.from('messages').insert({
      'conversation_id': convoId,
      'sender_id': uid,
      'body': text,
    });
  }
}
