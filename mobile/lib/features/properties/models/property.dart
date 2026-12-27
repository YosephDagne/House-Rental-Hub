enum PropertyType {
  apartment,
  house,
  villa,
  condominium,
  studio,
  room,
  commercial,
  office,
  shop,
  land;

  String get displayName {
    switch (this) {
      case PropertyType.apartment:
        return 'Apartment';
      case PropertyType.house:
        return 'House';
      case PropertyType.villa:
        return 'Villa';
      case PropertyType.condominium:
        return 'Condominium';
      case PropertyType.studio:
        return 'Studio';
      case PropertyType.room:
        return 'Single Room';
      case PropertyType.commercial:
        return 'Commercial';
      case PropertyType.office:
        return 'Office';
      case PropertyType.shop:
        return 'Shop';
      case PropertyType.land:
        return 'Land';
    }
  }

  String toApiString() => name.toUpperCase();

  static PropertyType fromString(String? value) {
    if (value == null) return PropertyType.apartment;
    switch (value.toUpperCase()) {
      case 'HOUSE':
        return PropertyType.house;
      case 'VILLA':
        return PropertyType.villa;
      case 'CONDOMINIUM':
        return PropertyType.condominium;
      case 'STUDIO':
        return PropertyType.studio;
      case 'ROOM':
        return PropertyType.room;
      case 'COMMERCIAL':
        return PropertyType.commercial;
      case 'OFFICE':
        return PropertyType.office;
      case 'SHOP':
        return PropertyType.shop;
      case 'LAND':
        return PropertyType.land;
      case 'APARTMENT':
      default:
        return PropertyType.apartment;
    }
  }
}

enum ListingType {
  rent,
  sale;

  String get displayName => this == ListingType.sale ? 'For Sale' : 'For Rent';
  String toApiString() => this == ListingType.sale ? 'SALE' : 'RENT';

  static ListingType fromString(String? value) {
    if (value != null &&
        (value.toUpperCase() == 'SALE' || value.toUpperCase() == 'SELL')) {
      return ListingType.sale;
    }
    return ListingType.rent;
  }
}

enum PropertyStatus {
  active,
  draft,
  pendingReview,
  rejected,
  inactive,
  rented,
  sold,
  expired;

  String get displayName {
    switch (this) {
      case PropertyStatus.active:
        return 'Active';
      case PropertyStatus.draft:
        return 'Draft';
      case PropertyStatus.pendingReview:
        return 'Pending Review';
      case PropertyStatus.rejected:
        return 'Rejected';
      case PropertyStatus.inactive:
        return 'Inactive';
      case PropertyStatus.rented:
        return 'Rented';
      case PropertyStatus.sold:
        return 'Sold';
      case PropertyStatus.expired:
        return 'Expired';
    }
  }

  String toApiString() {
    switch (this) {
      case PropertyStatus.pendingReview:
        return 'PENDING_REVIEW';
      case PropertyStatus.rejected:
        return 'REJECTED';
      case PropertyStatus.draft:
        return 'DRAFT';
      case PropertyStatus.inactive:
        return 'INACTIVE';
      case PropertyStatus.rented:
        return 'RENTED';
      case PropertyStatus.sold:
        return 'SOLD';
      case PropertyStatus.expired:
        return 'EXPIRED';
      case PropertyStatus.active:
        return 'ACTIVE';
    }
  }

  static PropertyStatus fromString(String? value) {
    switch (value?.toUpperCase()) {
      case 'DRAFT':
        return PropertyStatus.draft;
      case 'PENDING_REVIEW':
        return PropertyStatus.pendingReview;
      case 'INACTIVE':
      case 'SUSPENDED':
        return PropertyStatus.inactive;
      case 'REJECTED':
        return PropertyStatus.rejected;
      case 'RENTED':
        return PropertyStatus.rented;
      case 'SOLD':
        return PropertyStatus.sold;
      case 'EXPIRED':
        return PropertyStatus.expired;
      default:
        return PropertyStatus.active;
    }
  }
}

class PropertyLocation {
  final String region;
  final String city;
  final String subCity;
  final String woreda;
  final String neighborhood;
  final String specificArea;
  final String landmark;
  final double? latitude;
  final double? longitude;

  const PropertyLocation({
    required this.region,
    required this.city,
    this.subCity = '',
    this.woreda = '',
    this.neighborhood = '',
    this.specificArea = '',
    this.landmark = '',
    this.latitude,
    this.longitude,
  });

  String get formattedLocation {
    final parts = <String>[];
    if (specificArea.isNotEmpty) parts.add(specificArea);
    if (neighborhood.isNotEmpty) parts.add(neighborhood);
    if (subCity.isNotEmpty) parts.add(subCity);
    if (city.isNotEmpty) parts.add(city);
    if (region.isNotEmpty && region != city) parts.add(region);
    return parts.isEmpty ? 'Ethiopia' : parts.join(', ');
  }

  String get shortLocation {
    final parts = <String>[];
    if (subCity.isNotEmpty) parts.add(subCity);
    if (city.isNotEmpty) parts.add(city);
    return parts.isEmpty
        ? (region.isNotEmpty ? region : 'Addis Ababa')
        : parts.join(', ');
  }

  factory PropertyLocation.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const PropertyLocation(region: 'Addis Ababa', city: 'Addis Ababa');
    }
    return PropertyLocation(
      region: json['region'] as String? ?? 'Addis Ababa',
      city: json['city'] as String? ?? 'Addis Ababa',
      subCity: json['subCity'] as String? ?? '',
      woreda: json['woreda'] as String? ?? '',
      neighborhood: json['neighborhood'] as String? ?? '',
      specificArea: json['specificArea'] as String? ?? '',
      landmark: json['landmark'] as String? ?? '',
      latitude: json['latitude'] != null
          ? (json['latitude'] as num).toDouble()
          : null,
      longitude: json['longitude'] != null
          ? (json['longitude'] as num).toDouble()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'region': region,
      'city': city,
      if (subCity.isNotEmpty) 'subCity': subCity,
      if (woreda.isNotEmpty) 'woreda': woreda,
      if (neighborhood.isNotEmpty) 'neighborhood': neighborhood,
      if (specificArea.isNotEmpty) 'specificArea': specificArea,
      if (landmark.isNotEmpty) 'landmark': landmark,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    };
  }
}

class PropertyImage {
  final String url;
  final String publicId;
  final bool isCover;

  const PropertyImage({
    required this.url,
    this.publicId = '',
    this.isCover = false,
  });

  factory PropertyImage.fromJson(dynamic json) {
    if (json is String) {
      return PropertyImage(url: json);
    }
    if (json is Map<String, dynamic>) {
      return PropertyImage(
        url: json['url'] as String? ?? '',
        publicId: json['publicId'] as String? ?? '',
        isCover: json['isCover'] as bool? ?? false,
      );
    }
    return const PropertyImage(url: '');
  }

  Map<String, dynamic> toJson() => {
    'url': url,
    if (publicId.isNotEmpty) 'publicId': publicId,
    if (isCover) 'isCover': isCover,
  };
}

class LandlordSummary {
  final String id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String role;
  final String telegramUsername;
  final bool isVerified;
  final bool isIdentityVerified;

  const LandlordSummary({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    this.role = 'LANDLORD',
    this.telegramUsername = '',
    this.isVerified = false,
    this.isIdentityVerified = false,
  });

  factory LandlordSummary.fromJson(dynamic json) {
    if (json is Map<String, dynamic>) {
      return LandlordSummary(
        id: json['id'] as String? ?? json['_id'] as String? ?? '',
        fullName: json['fullName'] as String? ?? 'Landlord',
        email: json['email'] as String? ?? '',
        phoneNumber:
            json['phoneNumber'] as String? ?? json['phone'] as String? ?? '',
        role: json['role'] as String? ?? 'LANDLORD',
        telegramUsername: json['socialLinks'] is Map
            ? ((json['socialLinks'] as Map)['telegram']?.toString() ?? '')
            : (json['telegramUsername'] as String? ?? ''),
        isVerified: json['isVerified'] as bool? ?? false,
        isIdentityVerified: json['isIdentityVerified'] as bool? ?? false,
      );
    }
    return LandlordSummary(
      id: json?.toString() ?? '',
      fullName: 'Landlord',
      email: '',
      phoneNumber: '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'email': email,
      'phoneNumber': phoneNumber,
    };
  }
}

class Property {
  final String id;
  final String landlordId;
  final LandlordSummary? landlord;
  final String title;
  final String description;
  final PropertyType propertyType;
  final ListingType listingType;
  final double monthlyRent;
  final String priceType;
  final int advanceMonths;
  final DateTime? expiresAt;
  final int viewCount;
  final int contactCount;
  final PropertyLocation location;
  final int bedrooms;
  final int bathrooms;
  final int? floorNumber;
  final int? totalFloors;
  final double area;
  final String furnishingStatus;
  final bool parkingAvailable;
  final bool isNegotiable;
  final double? additionalCosts;
  final String additionalCostsNote;
  final String contactName;
  final String contactPhone;
  final String alternativePhone;
  final String preferredContact;
  final String listedByRole;
  final String additionalNotes;
  final List<String> amenities;
  final List<PropertyImage> images;
  final String videoUrl;
  final bool isAvailable;
  final bool isFeatured;
  final PropertyStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Property({
    required this.id,
    required this.landlordId,
    this.landlord,
    required this.title,
    required this.description,
    required this.propertyType,
    this.listingType = ListingType.rent,
    required this.monthlyRent,
    this.priceType = 'MONTHLY',
    this.advanceMonths = 1,
    this.expiresAt,
    this.viewCount = 0,
    this.contactCount = 0,
    required this.location,
    required this.bedrooms,
    required this.bathrooms,
    this.floorNumber,
    this.totalFloors,
    required this.area,
    this.furnishingStatus = 'UNFURNISHED',
    this.parkingAvailable = false,
    this.isNegotiable = false,
    this.additionalCosts,
    this.additionalCostsNote = '',
    this.contactName = '',
    this.contactPhone = '',
    this.alternativePhone = '',
    this.preferredContact = 'PHONE',
    this.listedByRole = 'OWNER',
    this.additionalNotes = '',
    this.amenities = const [],
    this.images = const [],
    this.videoUrl = '',
    this.isAvailable = true,
    this.isFeatured = false,
    this.status = PropertyStatus.active,
    this.createdAt,
    this.updatedAt,
  });

  String get formattedRent {
    final formatted = monthlyRent
        .toStringAsFixed(0)
        .replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
    if (listingType == ListingType.sale) {
      return '$formatted ETB';
    }
    return '$formatted ETB / ${priceType == 'YEARLY' ? 'year' : 'month'}';
  }

  String get priceLabel => listingType == ListingType.sale
      ? 'Price'
      : priceType == 'YEARLY'
      ? 'Yearly Rent'
      : 'Monthly Rent';

  String get primaryImageUrl {
    final cover = images.where((img) => img.isCover && img.url.isNotEmpty);
    if (cover.isNotEmpty) return cover.first.url;
    if (images.isNotEmpty && images.first.url.isNotEmpty) {
      return images.first.url;
    }
    return '';
  }

  String get specsSummary {
    final bedText = bedrooms == 1 ? '1 Bed' : '$bedrooms Beds';
    final bathText = bathrooms == 1 ? '1 Bath' : '$bathrooms Baths';
    final areaText = '${area.toStringAsFixed(0)} m²';
    return '$bedText • $bathText • $areaText';
  }

  String get landlordDisplayName =>
      contactName.isNotEmpty ? contactName : (landlord?.fullName ?? 'Landlord');
  String get landlordPhone =>
      contactPhone.isNotEmpty ? contactPhone : (landlord?.phoneNumber ?? '');

  factory Property.fromJson(Map<String, dynamic> json) {
    // Landlord parsing: can be an ObjectId string or populated User object
    String lId = '';
    LandlordSummary? lSummary;
    if (json['landlord'] is Map<String, dynamic>) {
      lSummary = LandlordSummary.fromJson(json['landlord']);
      lId = lSummary.id;
    } else if (json['landlord'] != null) {
      lId = json['landlord'].toString();
    }

    // Images parsing
    final rawImages = json['images'] as List<dynamic>? ?? [];
    final imageList = rawImages
        .map((img) => PropertyImage.fromJson(img))
        .where((img) => img.url.isNotEmpty)
        .toList();

    // Amenities & extra structured fields parsing
    final rawAmenities = json['amenities'] as List<dynamic>? ?? [];
    final amenityList = rawAmenities.map((a) => a.toString()).toList();
    final priceObj = json['price'] is Map<String, dynamic>
        ? json['price'] as Map<String, dynamic>
        : null;
    final contactObj = json['contactInfo'] is Map<String, dynamic>
        ? json['contactInfo'] as Map<String, dynamic>
        : null;
    final resolvedPrice =
        (json['monthlyRent'] as num?)?.toDouble() ??
        (priceObj?['amount'] as num?)?.toDouble() ??
        0.0;

    return Property(
      id: json['id'] as String? ?? json['_id'] as String? ?? '',
      landlordId: lId,
      landlord: lSummary,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      propertyType: PropertyType.fromString(json['propertyType'] as String?),
      listingType: ListingType.fromString(json['listingType'] as String?),
      monthlyRent: resolvedPrice,
      priceType:
          priceObj?['priceType'] as String? ??
          (json['listingType'] == 'SALE' ? 'TOTAL' : 'MONTHLY'),
      advanceMonths: (priceObj?['advanceMonths'] as num?)?.toInt() ?? 1,
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'].toString())
          : null,
      viewCount: (json['viewCount'] as num?)?.toInt() ?? 0,
      contactCount: (json['contactCount'] as num?)?.toInt() ?? 0,
      location: PropertyLocation.fromJson(
        json['location'] as Map<String, dynamic>?,
      ),
      bedrooms: (json['bedrooms'] as num?)?.toInt() ?? 0,
      bathrooms: (json['bathrooms'] as num?)?.toInt() ?? 0,
      floorNumber: (json['floorNumber'] as num?)?.toInt(),
      totalFloors: (json['totalFloors'] as num?)?.toInt(),
      area: (json['area'] as num?)?.toDouble() ?? 0.0,
      furnishingStatus:
          (json['furnishingStatus'] as String?) ??
          ((json['isFurnished'] == true) ? 'FULLY_FURNISHED' : 'UNFURNISHED'),
      parkingAvailable: json['parkingAvailable'] as bool? ?? false,
      isNegotiable: priceObj?['isNegotiable'] as bool? ?? false,
      additionalCosts: (priceObj?['additionalCosts'] as num?)?.toDouble(),
      additionalCostsNote: priceObj?['additionalCostsNote'] as String? ?? '',
      contactName: contactObj?['fullName'] as String? ?? '',
      contactPhone: contactObj?['phoneNumber'] as String? ?? '',
      alternativePhone: contactObj?['alternativePhone'] as String? ?? '',
      preferredContact: contactObj?['preferredContact'] as String? ?? 'PHONE',
      listedByRole: json['listedByRole'] as String? ?? 'OWNER',
      additionalNotes: json['additionalNotes'] as String? ?? '',
      amenities: amenityList,
      images: imageList,
      videoUrl: json['videoUrl'] as String? ?? '',
      isAvailable: json['isAvailable'] as bool? ?? true,
      isFeatured: json['isFeatured'] as bool? ?? false,
      status: PropertyStatus.fromString(json['status'] as String?),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'propertyType': propertyType.toApiString(),
      'listingType': listingType.toApiString(),
      'monthlyRent': monthlyRent,
      'price': {
        'amount': monthlyRent,
        'currency': 'ETB',
        'priceType': priceType,
        'advanceMonths': advanceMonths,
      },
      'location': location.toJson(),
      'bedrooms': bedrooms,
      'bathrooms': bathrooms,
      if (floorNumber != null) 'floorNumber': floorNumber,
      'area': area,
      'amenities': amenities,
      'images': images.map((img) => img.toJson()).toList(),
      if (videoUrl.isNotEmpty) 'videoUrl': videoUrl,
      'isAvailable': isAvailable,
      'status': status.toApiString(),
    };
  }
}

class PropertyListResponse {
  final List<Property> properties;
  final int total;
  final int page;
  final int totalPages;

  const PropertyListResponse({
    required this.properties,
    required this.total,
    required this.page,
    required this.totalPages,
  });

  factory PropertyListResponse.fromJson(Map<String, dynamic> json) {
    final list = (json['properties'] as List<dynamic>? ?? [])
        .map((p) => Property.fromJson(p as Map<String, dynamic>))
        .toList();
    final meta = json['pagination'] as Map<String, dynamic>?;

    return PropertyListResponse(
      properties: list,
      total:
          (meta?['total'] as num?)?.toInt() ??
          (json['total'] as num?)?.toInt() ??
          list.length,
      page:
          (meta?['page'] as num?)?.toInt() ??
          (json['page'] as num?)?.toInt() ??
          1,
      totalPages:
          (meta?['totalPages'] as num?)?.toInt() ??
          (json['totalPages'] as num?)?.toInt() ??
          1,
    );
  }
}
