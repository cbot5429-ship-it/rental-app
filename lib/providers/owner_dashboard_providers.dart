import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../main.dart' show supabase;
import '../services/auth_session.dart';

class OwnerDashboardData {
  const OwnerDashboardData({
    required this.properties,
    required this.pendingRequests,
  });
  final List<Map<String, dynamic>> properties;
  final int pendingRequests;
}

final ownerDashboardProvider = FutureProvider<OwnerDashboardData>((ref) async {
  final uid = AuthSession.requireId();
  final props = await supabase
      .from('properties')
      .select()
      .eq('owner_id', uid)
      .order('created_at', ascending: false);
  final reqs = await supabase
      .from('rental_requests')
      .select('id')
      .eq('owner_id', uid)
      .eq('status', 'pending');
  return OwnerDashboardData(
    properties: List<Map<String, dynamic>>.from(props),
    pendingRequests: reqs.length,
  );
});
