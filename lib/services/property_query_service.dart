import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/property_filter.dart';

/// Strips characters that are syntax in a PostgREST `.or()` filter string or
/// wildcards in `ilike`. Used on free-text search input so it cannot alter the
/// query structure.
String sanitizeSearchTerm(String term) =>
    term.trim().replaceAll(RegExp(r'[%_,()\\]'), '');

/// Property search queries. Client-injected for testability.
class PropertyQueryService {
  PropertyQueryService(this._db);

  final SupabaseClient _db;

  Future<List<Map<String, dynamic>>> search(
    PropertyFilter f, {
    int offset = 0,
    int limit = 20,
  }) async {
    var q = _db.from('properties').select().eq('is_available', true);

    if (f.listingType != null) q = q.eq('listing_type', f.listingType!);

    // PostgREST's `.or()` filter is a single string where commas, parentheses
    // and backslashes are syntax, while `ilike` treats `%` and `_` as
    // wildcards. Strip those characters from user input so a search term can
    // never alter the filter expression.
    if (f.searchQuery != null && f.searchQuery!.trim().isNotEmpty) {
      final term = sanitizeSearchTerm(f.searchQuery!);
      if (term.isNotEmpty) {
        final pattern = '%$term%';
        q = q.or(
          'title.ilike.$pattern,city.ilike.$pattern,pincode.ilike.$pattern',
        );
      }
    }

    if (f.city != null && f.city!.trim().isNotEmpty) {
      q = q.ilike('city', '%${f.city!.trim()}%');
    }
    if (f.minPrice != null) q = q.gte('price_per_month', f.minPrice!);
    if (f.maxPrice != null) q = q.lte('price_per_month', f.maxPrice!);
    if (f.minBedrooms != null) q = q.gte('bedrooms', f.minBedrooms!);
    if (f.minBathrooms != null) q = q.gte('bathrooms', f.minBathrooms!);
    if (f.propertyType != null) q = q.eq('property_type', f.propertyType!);
    if (f.furnishing != null) q = q.eq('furnishing', f.furnishing!);

    // Sorting happens in Postgres so pagination stays correct across pages.
    final ordered = switch (f.sortBy) {
      'price_asc' => q.order('price_per_month', ascending: true),
      'price_desc' => q.order('price_per_month', ascending: false),
      'beds' => q.order('bedrooms', ascending: false),
      _ => q.order('created_at', ascending: false),
    };

    return await ordered.range(offset, offset + limit - 1);
  }

  /// Single listing used when a deep link arrives without a cached object.
  Future<Map<String, dynamic>> byId(String id) {
    return _db.from('properties').select().eq('id', id).single();
  }

  /// Listings for the home carousel. Uses the featured flag when the owner has
  /// set one, otherwise falls back to the newest available listings so the
  /// section is never empty on a fresh database.
  Future<List<Map<String, dynamic>>> featured(String listingType) async {
    final marked = await _db
        .from('properties')
        .select()
        .eq('is_available', true)
        .eq('is_featured', true)
        .eq('listing_type', listingType)
        .order('created_at', ascending: false)
        .limit(6);
    if (marked.isNotEmpty) return marked;

    return await _db
        .from('properties')
        .select()
        .eq('is_available', true)
        .eq('listing_type', listingType)
        .order('created_at', ascending: false)
        .limit(6);
  }
}
