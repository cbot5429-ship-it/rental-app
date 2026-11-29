import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../main.dart' show supabase;
import '../models/profile.dart';

final profileProvider = FutureProvider<Profile?>((ref) async {
  final user = supabase.auth.currentUser;
  if (user == null) return null;
  final row = await supabase
      .from('profiles')
      .select()
      .eq('id', user.id)
      .maybeSingle();
  if (row == null) return null;
  return Profile.fromJson(row);
});
