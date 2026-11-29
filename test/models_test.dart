import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/models/property.dart';
import 'package:flutter_application_1/models/profile.dart';
import 'package:flutter_application_1/models/property_filter.dart';

void main() {
  test('Property.fromJson parses a Supabase row', () {
    final p = Property.fromJson({
      'id': 'abc',
      'owner_id': 'owner-1',
      'title': '3bhk for sale',
      'city': 'Chennai',
      'pincode': '600001',
      'price_per_month': '9000000',
      'bedrooms': 3,
      'bathrooms': 2,
      'property_type': 'Apartment',
      'furnishing': 'Furnished',
      'listing_type': 'buy',
      'images': ['https://example.com/a.jpg'],
      'is_available': true,
      'description': 'Nice place',
      'created_at': '2026-01-01T00:00:00Z',
    });

    expect(p.id, 'abc');
    expect(p.title, '3bhk for sale');
    expect(p.pricePerMonth, 9000000.0);
    expect(p.bedrooms, 3);
    expect(p.images, hasLength(1));
    expect(p.listingType, 'buy');
    expect(p.isAvailable, isTrue);

    final roundTrip = Property.fromJson(p.toJson());
    expect(roundTrip.id, p.id);
    expect(roundTrip.pricePerMonth, p.pricePerMonth);
  });

  test('Property.fromJson tolerates missing fields', () {
    final p = Property.fromJson({'id': 'x'});
    expect(p.id, 'x');
    expect(p.title, '');
    expect(p.pricePerMonth, 0.0);
    expect(p.images, isEmpty);
  });

  test('Profile.fromJson parses a profile row', () {
    final profile = Profile.fromJson({
      'id': 'u1',
      'full_name': 'Ada Lovelace',
      'phone': '999',
      'avatar_url': 'https://example.com/avatar.png',
      'is_admin': true,
    });

    expect(profile.id, 'u1');
    expect(profile.fullName, 'Ada Lovelace');
    expect(profile.isAdmin, isTrue);

    final roundTrip = Profile.fromJson(profile.toJson());
    expect(roundTrip.fullName, profile.fullName);
  });

  test('PropertyFilter.copyWith preserves untouched fields', () {
    final f = PropertyFilter()
      ..city = 'Delhi'
      ..minPrice = 1000;
    final updated = f.copyWith(maxPrice: 5000);
    expect(updated.city, 'Delhi');
    expect(updated.minPrice, 1000);
    expect(updated.maxPrice, 5000);
  });

  test('PropertyFilter.copyWith preserves and updates sortBy', () {
    final f = PropertyFilter()
      ..city = 'Pune'
      ..sortBy = 'price_desc';
    final updated = f.copyWith(sortBy: 'beds');
    expect(updated.city, 'Pune');
    expect(updated.sortBy, 'beds');
    expect(f.sortBy, 'price_desc');
  });
}
