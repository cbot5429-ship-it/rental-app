import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/property.dart';
import 'service_providers.dart';

/// All properties the current user has favourited.
final favoritesProvider = FutureProvider<List<Property>>((ref) async {
  final rows = await ref.read(favoriteServiceProvider).myFavorites();
  return rows.map(Property.fromJson).toList();
});

/// Whether a single property is favourited. Family so each card can watch
/// its own state without rebuilding the whole list.
final isFavoriteProvider = FutureProvider.family<bool, String>((
  ref,
  propertyId,
) {
  return ref.read(favoriteServiceProvider).isFavorite(propertyId);
});
