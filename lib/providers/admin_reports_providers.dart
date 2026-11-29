import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/admin_service.dart';
import 'service_providers.dart';

/// Server-authoritative overview data. The RPC rejects non-admins, so a
/// failed read is an access problem rather than an empty marketplace.
final adminOverviewProvider = FutureProvider<AdminOverview>((ref) {
  return ref.watch(adminServiceProvider).overview();
});

final adminReportsProvider = FutureProvider<List<AdminReport>>((ref) {
  return ref.watch(adminServiceProvider).reports();
});
