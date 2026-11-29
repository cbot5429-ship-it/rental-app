import 'package:supabase_flutter/supabase_flutter.dart';

/// Helpers for reading the signed-in user without risking a null-check crash.
///
/// The GoRouter redirect sends anonymous users to /login, but a session can
/// still expire between a screen building and an async action completing
/// (token refresh failure, app backgrounded, network drop). Every service and
/// screen should go through these helpers instead of `auth.currentUser!`.
class AuthSession {
  static SupabaseClient get _db => Supabase.instance.client;

  /// Returns the current user's id, or `null` when there is no active session.
  static String? idOrNull() => _db.auth.currentUser?.id;

  /// Returns the current user's email, or `null` when there is no session.
  static String? emailOrNull() => _db.auth.currentUser?.email;

  /// Throws a readable error when the session is gone.
  ///
  /// Use this in write paths where silently returning would hide a failure.
  static String requireId() {
    final id = idOrNull();
    if (id == null) {
      throw const SessionExpiredException();
    }
    return id;
  }
}

/// Thrown when an operation needs a signed-in user but the session expired.
class SessionExpiredException implements Exception {
  const SessionExpiredException();

  @override
  String toString() => 'Your session has expired. Please log in again.';
}
