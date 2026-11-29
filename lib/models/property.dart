/// A single rental/sale listing.
///
/// Replaces the raw `Map<String, dynamic>` that was threaded through every
/// screen, service and widget. Fields are typed so a missing or mistyped key
/// fails at compile time instead of crashing at runtime.
class Property {
  const Property({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.city,
    this.pincode = '',
    required this.pricePerMonth,
    this.bedrooms = 0,
    this.bathrooms = 0,
    this.propertyType,
    this.furnishing,
    this.listingType = 'rent',
    this.images = const <String>[],
    this.isAvailable = true,
    this.isFeatured = false,
    this.description,
    this.createdAt,
  });

  final String id;
  final String ownerId;
  final String title;
  final String city;
  final String pincode;
  final double pricePerMonth;
  final int bedrooms;
  final int bathrooms;
  final String? propertyType;
  final String? furnishing;
  final String listingType;
  final List<String> images;
  final bool isAvailable;
  final bool isFeatured;
  final String? description;
  final DateTime? createdAt;

  factory Property.fromJson(Map<String, dynamic> json) {
    final rawImages = json['images'];
    return Property(
      id: (json['id'] ?? '').toString(),
      ownerId: (json['owner_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      pincode: (json['pincode'] ?? '').toString(),
      pricePerMonth: _toDouble(json['price_per_month']),
      bedrooms: _toInt(json['bedrooms']),
      bathrooms: _toInt(json['bathrooms']),
      propertyType: json['property_type']?.toString(),
      furnishing: json['furnishing']?.toString(),
      listingType: (json['listing_type'] ?? 'rent').toString(),
      images: rawImages is List
          ? rawImages.map((e) => e.toString()).toList()
          : const <String>[],
      isAvailable: json['is_available'] != false,
      isFeatured: json['is_featured'] == true,
      description: json['description']?.toString(),
      createdAt: _toDateTime(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'owner_id': ownerId,
    'title': title,
    'city': city,
    'pincode': pincode,
    'price_per_month': pricePerMonth,
    'bedrooms': bedrooms,
    'bathrooms': bathrooms,
    'property_type': propertyType,
    'furnishing': furnishing,
    'listing_type': listingType,
    'images': images,
    'is_available': isAvailable,
    'is_featured': isFeatured,
    'description': description,
    'created_at': createdAt?.toIso8601String(),
  };

  Property copyWith({
    String? id,
    String? ownerId,
    String? title,
    String? city,
    String? pincode,
    double? pricePerMonth,
    int? bedrooms,
    int? bathrooms,
    String? propertyType,
    String? furnishing,
    String? listingType,
    List<String>? images,
    bool? isAvailable,
    bool? isFeatured,
    String? description,
    DateTime? createdAt,
  }) {
    return Property(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      city: city ?? this.city,
      pincode: pincode ?? this.pincode,
      pricePerMonth: pricePerMonth ?? this.pricePerMonth,
      bedrooms: bedrooms ?? this.bedrooms,
      bathrooms: bathrooms ?? this.bathrooms,
      propertyType: propertyType ?? this.propertyType,
      furnishing: furnishing ?? this.furnishing,
      listingType: listingType ?? this.listingType,
      images: images ?? this.images,
      isAvailable: isAvailable ?? this.isAvailable,
      isFeatured: isFeatured ?? this.isFeatured,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static double _toDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0.0;
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  static DateTime? _toDateTime(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }
}
