class PropertyFilter {
  String? city;
  double? minPrice;
  double? maxPrice;
  int? minBedrooms;
  int? minBathrooms;
  String? propertyType;
  String? furnishing;
  String? listingType; // 'buy', 'rent', 'commercial'
  String? searchQuery;
  String sortBy = 'newest'; // newest | price_asc | price_desc | beds

  int get activeCount {
    int n = 0;
    if (city?.isNotEmpty ?? false) n++;
    if (minPrice != null) n++;
    if (maxPrice != null) n++;
    if (minBedrooms != null) n++;
    if (minBathrooms != null) n++;
    if (propertyType != null) n++;
    if (furnishing != null) n++;
    return n;
  }

  PropertyFilter copyWith({
    String? city,
    double? minPrice,
    double? maxPrice,
    int? minBedrooms,
    int? minBathrooms,
    String? propertyType,
    String? furnishing,
    String? listingType,
    String? searchQuery,
    String? sortBy,
  }) {
    return PropertyFilter()
      ..city = city ?? this.city
      ..minPrice = minPrice ?? this.minPrice
      ..maxPrice = maxPrice ?? this.maxPrice
      ..minBedrooms = minBedrooms ?? this.minBedrooms
      ..minBathrooms = minBathrooms ?? this.minBathrooms
      ..propertyType = propertyType ?? this.propertyType
      ..furnishing = furnishing ?? this.furnishing
      ..listingType = listingType ?? this.listingType
      ..searchQuery = searchQuery ?? this.searchQuery
      ..sortBy = sortBy ?? this.sortBy;
  }
}
