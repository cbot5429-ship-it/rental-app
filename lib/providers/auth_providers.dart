import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The single Supabase client, available anywhere via `ref.read`.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Live auth state stream. Rebuilds any widget that watches it when the
/// user signs in or out.
final authStateProvider = StreamProvider<AuthState>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange;
});

/// Convenience: the currently signed-in user, or null.
final currentUserProvider = Provider<User?>((ref) {
  final state = ref.watch(authStateProvider).valueOrNull;
  return state?.session?.user ?? Supabase.instance.client.auth.currentUser;
});
