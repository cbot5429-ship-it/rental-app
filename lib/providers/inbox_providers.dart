import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'service_providers.dart';

final inboxProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  return ref.read(messageServiceProvider).myConversations();
});
