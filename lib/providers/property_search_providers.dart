import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/property.dart';
import '../models/property_filter.dart';
import 'service_providers.dart';

/// The active filter. Screens mutate this (e.g. from the filter sheet) and the
/// paginated list provider below re-runs automatically.
final propertyFilterProvider = StateProvider<PropertyFilter>((ref) {
  return PropertyFilter();
});

/// True while a "load more" page is in flight. Separate from [propertyListProvider]
/// so the existing list stays visible instead of flashing a skeleton.
final propertyListLoadingMoreProvider = StateProvider<bool>((ref) => false);

/// Paginated search results for the current filter.
///
/// Only the first page is fetched up front; `loadMore()` appends subsequent
/// pages. Changing the filter rebuilds the notifier and starts from page one.
final propertyListProvider =
    AsyncNotifierProvider<PropertyListNotifier, List<Property>>(
      PropertyListNotifier.new,
    );

class PropertyListNotifier extends AsyncNotifier<List<Property>> {
  static const pageSize = 20;

  int _offset = 0;
  bool _hasMore = true;
  PropertyFilter _filter = PropertyFilter();

  bool get hasMore => _hasMore;

  @override
  Future<List<Property>> build() async {
    _filter = ref.watch(propertyFilterProvider);
    _offset = 0;
    _hasMore = true;
    ref.read(propertyListLoadingMoreProvider.notifier).state = false;

    final rows = await ref
        .read(propertyQueryServiceProvider)
        .search(_filter, limit: pageSize);
    _offset = rows.length;
    if (rows.length < pageSize) _hasMore = false;

    // Favourited listings are surfaced first within the same category/filter.
    final favIds = await _favoriteIds(ref);
    final props = rows.map(Property.fromJson).toList();
    final favs = props.where((p) => favIds.contains(p.id)).toList();
    final rest = props.where((p) => !favIds.contains(p.id)).toList();
    return [...favs, ...rest];
  }

  /// Appends the next page. Safe to call repeatedly (scroll events fire often).
  Future<void> loadMore() async {
    final loading = ref.read(propertyListLoadingMoreProvider.notifier);
    if (!_hasMore || loading.state) return;

    loading.state = true;
    try {
      final rows = await ref
          .read(propertyQueryServiceProvider)
          .search(_filter, offset: _offset, limit: pageSize);
      _offset += rows.length;
      if (rows.length < pageSize) _hasMore = false;

      final favIds = await _favoriteIds(ref);
      final props = rows.map(Property.fromJson).toList();
      final favs = props.where((p) => favIds.contains(p.id)).toList();
      final rest = props.where((p) => !favIds.contains(p.id)).toList();

      final current = state.value ?? const <Property>[];
      state = AsyncData([...current, ...favs, ...rest]);
    } finally {
      loading.state = false;
    }
  }

  /// Clears the cache and refetches page one.
  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }
}

/// Home-screen carousel, keyed by listing type. Deliberately independent of
/// [propertyFilterProvider] so searching elsewhere in the app cannot change
/// what the home screen shows.
final featuredPropertiesProvider =
    FutureProvider.family<List<Property>, String>((ref, listingType) async {
      final rows = await ref
          .read(propertyQueryServiceProvider)
          .featured(listingType);

      final favIds = await _favoriteIds(ref);
      final props = rows.map(Property.fromJson).toList();
      final favs = props.where((p) => favIds.contains(p.id)).toList();
      final rest = props.where((p) => !favIds.contains(p.id)).toList();
      return [...favs, ...rest];
    });

/// Returns the set of property ids the current user has favourited, or an
/// empty set when not signed in / on failure.
Future<Set<String>> _favoriteIds(Ref ref) async {
  try {
    final rows = await ref.read(favoriteServiceProvider).myFavorites();
    return rows.map((row) => row['id'].toString()).toSet();
  } catch (_) {
    return <String>{};
  }
}
