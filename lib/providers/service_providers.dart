import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/admin_service.dart';
import '../services/favorite_service.dart';
import '../services/image_service.dart';
import '../services/maintenance_service.dart';
import '../services/message_service.dart';
import '../services/property_query_service.dart';
import '../services/rental_request_service.dart';
import '../services/review_service.dart';

/// The shared Supabase client. Override this provider in tests to swap in a
/// fake client without touching any service.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

final favoriteServiceProvider = Provider<FavoriteService>((ref) {
  return FavoriteService(ref.watch(supabaseClientProvider));
});

final messageServiceProvider = Provider<MessageService>((ref) {
  return MessageService(ref.watch(supabaseClientProvider));
});

final reviewServiceProvider = Provider<ReviewService>((ref) {
  return ReviewService(ref.watch(supabaseClientProvider));
});

final maintenanceServiceProvider = Provider<MaintenanceService>((ref) {
  return MaintenanceService(ref.watch(supabaseClientProvider));
});

final rentalRequestServiceProvider = Provider<RentalRequestService>((ref) {
  return RentalRequestService(ref.watch(supabaseClientProvider));
});

final imageServiceProvider = Provider<ImageService>((ref) {
  return ImageService(ref.watch(supabaseClientProvider));
});

final propertyQueryServiceProvider = Provider<PropertyQueryService>((ref) {
  return PropertyQueryService(ref.watch(supabaseClientProvider));
});

final adminServiceProvider = Provider<AdminService>((ref) {
  return AdminService(ref.watch(supabaseClientProvider));
});
