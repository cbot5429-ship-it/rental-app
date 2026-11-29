import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'service_providers.dart';

final myRequestsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.read(rentalRequestServiceProvider).mySentRequests();
});

final incomingRequestsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) {
  return ref.read(rentalRequestServiceProvider).incomingRequests();
});
