import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/result.dart';
import '../models/property.dart';

class PropertyService {
  final ApiService _apiService;

  PropertyService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  /// Create a new rental property (Landlord only)
  Future<Result<Property>> createProperty(
    Map<String, dynamic> propertyData,
  ) async {
    final result = await _apiService.post(
      ApiConstants.properties,
      body: propertyData,
      requireAuth: true,
    );

    if (result.isSuccess && result.data != null) {
      try {
        final data = result.data is Map ? result.data['data'] : null;
        final propJson = data is Map ? data['property'] : null;
        if (propJson != null) {
          return Result.success(Property.fromJson(propJson));
        }
      } catch (e) {
        return Result.failure('Failed to parse property response: $e');
      }
    }

    return Result.failure(
      result.error ?? 'Failed to create property',
      statusCode: result.statusCode,
    );
  }

  /// Browse properties with optional filters & pagination
  Future<Result<PropertyListResponse>> getProperties({
    String? city,
    String? region,
    String? propertyType,
    String? listingType,
    String? search,
    num? minRent,
    num? maxRent,
    int? bedrooms,
    int? minBedrooms,
    int? minBathrooms,
    int? minYearBuilt,
    int? maxYearBuilt,
    bool? parkingAvailable,
    bool? isFeatured,
    bool? isSponsored,
    bool? isAvailable,
    bool? isFurnished,
    List<String>? amenities,
    double? latitude,
    double? longitude,
    double? radiusKm,
    String? sortBy,
    int page = 1,
    int limit = 20,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };

    if (city != null && city.trim().isNotEmpty) {
      queryParams['city'] = city.trim();
    }
    if (region != null && region.trim().isNotEmpty) {
      queryParams['region'] = region.trim();
    }
    if (propertyType != null && propertyType.trim().isNotEmpty) {
      queryParams['propertyType'] = propertyType.trim().toUpperCase();
    }
    if (listingType != null && listingType.trim().isNotEmpty) {
      queryParams['listingType'] = listingType.trim().toUpperCase();
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (minRent != null && minRent > 0) {
      queryParams['minRent'] = minRent.toString();
    }
    if (maxRent != null && maxRent > 0) {
      queryParams['maxRent'] = maxRent.toString();
    }
    if (bedrooms != null && bedrooms >= 0) {
      queryParams['bedrooms'] = bedrooms.toString();
    }
    if (minBedrooms != null && minBedrooms > 0) {
      queryParams['minBedrooms'] = minBedrooms.toString();
    }
    if (minBathrooms != null && minBathrooms > 0) {
      queryParams['minBathrooms'] = minBathrooms.toString();
    }
    if (minYearBuilt != null && minYearBuilt > 0) {
      queryParams['minYearBuilt'] = minYearBuilt.toString();
    }
    if (maxYearBuilt != null && maxYearBuilt < 2027) {
      queryParams['maxYearBuilt'] = maxYearBuilt.toString();
    }
    if (parkingAvailable != null) {
      queryParams['parkingAvailable'] = parkingAvailable.toString();
    }
    if (isFeatured != null) {
      queryParams['isFeatured'] = isFeatured.toString();
    }
    if (isSponsored != null) {
      queryParams['isSponsored'] = isSponsored.toString();
    }
    if (isAvailable != null) {
      queryParams['isAvailable'] = isAvailable.toString();
    }
    if (isFurnished != null) {
      queryParams['isFurnished'] = isFurnished.toString();
    }
    if (amenities != null && amenities.isNotEmpty) {
      queryParams['amenities'] = amenities.join(',');
    }
    if (latitude != null && longitude != null && radiusKm != null) {
      queryParams['latitude'] = latitude.toString();
      queryParams['longitude'] = longitude.toString();
      queryParams['radiusKm'] = radiusKm.toString();
    }
    if (sortBy != null && sortBy.trim().isNotEmpty) {
      queryParams['sortBy'] = sortBy.trim();
    }

    final queryString = Uri(queryParameters: queryParams).query;
    final endpoint = '${ApiConstants.properties}?$queryString';

    final result = await _apiService.get(endpoint, requireAuth: false);

    if (result.isSuccess && result.data != null) {
      try {
        final data = result.data is Map ? result.data['data'] : null;
        if (data is Map<String, dynamic>) {
          return Result.success(PropertyListResponse.fromJson(data));
        }
      } catch (e) {
        return Result.failure('Failed to parse property list: $e');
      }
    }

    return Result.failure(
      result.error ?? 'Failed to load properties',
      statusCode: result.statusCode,
    );
  }

  /// Fetch deduplicated home sections (featured, sponsored, recent)
  Future<Result<Map<String, List<Property>>>> getHomeSections() async {
    final result = await _apiService.get(
      ApiConstants.propertySections,
      requireAuth: false,
    );
    if (result.isSuccess && result.data != null) {
      try {
        final data = result.data is Map ? result.data['data'] : null;
        if (data is Map) {
          List<Property> parseList(dynamic raw) {
            if (raw is! List) return <Property>[];
            return raw
                .whereType<Map<String, dynamic>>()
                .map(Property.fromJson)
                .toList();
          }

          return Result.success({
            'featured': parseList(data['featured']),
            'sponsored': parseList(data['sponsored']),
            'recent': parseList(data['recent']),
          });
        }
      } catch (e) {
        return Result.failure('Failed to parse home sections: $e');
      }
    }
    return Result.failure(
      result.error ?? 'Failed to load home sections',
      statusCode: result.statusCode,
    );
  }

  /// Get property by ID
  Future<Result<Property>> getPropertyById(String id) async {
    final result = await _apiService.get(
      ApiConstants.propertyById(id),
      requireAuth: false,
    );

    if (result.isSuccess && result.data != null) {
      try {
        final data = result.data is Map ? result.data['data'] : null;
        final propJson = data is Map ? data['property'] : null;
        if (propJson != null) {
          return Result.success(Property.fromJson(propJson));
        }
      } catch (e) {
        return Result.failure('Failed to parse property details: $e');
      }
    }

    return Result.failure(
      result.error ?? 'Property not found',
      statusCode: result.statusCode,
    );
  }

  Future<Result<List<Property>>> getSimilarProperties(String id) async {
    final result = await _apiService.get(
      ApiConstants.propertySimilar(id),
      requireAuth: false,
    );
    if (result.isSuccess && result.data is Map) {
      final data = result.data['data'];
      final raw = data is Map ? data['properties'] : null;
      if (raw is List) {
        return Result.success(
          raw.whereType<Map<String, dynamic>>().map(Property.fromJson).toList(),
        );
      }
    }
    return Result.failure(
      result.error ?? 'Failed to load similar listings',
      statusCode: result.statusCode,
    );
  }

  Future<Result<void>> recordContact(String id, String channel) async {
    final result = await _apiService.post(
      ApiConstants.propertyContact(id),
      body: {'channel': channel},
      requireAuth: false,
    );
    if (result.isSuccess) return Result.success(null);
    return Result.failure(
      result.error ?? 'Failed to record contact action',
      statusCode: result.statusCode,
    );
  }

  /// Get properties owned by authenticated landlord
  Future<Result<PropertyListResponse>> getLandlordProperties({
    int page = 1,
    int limit = 20,
  }) async {
    final endpoint = '${ApiConstants.myProperties}?page=$page&limit=$limit';
    final result = await _apiService.get(endpoint, requireAuth: true);

    if (result.isSuccess && result.data != null) {
      try {
        final data = result.data is Map ? result.data['data'] : null;
        if (data is Map<String, dynamic>) {
          return Result.success(PropertyListResponse.fromJson(data));
        }
      } catch (e) {
        return Result.failure('Failed to parse landlord properties: $e');
      }
    }

    return Result.failure(
      result.error ?? 'Failed to load your properties',
      statusCode: result.statusCode,
    );
  }

  /// Update property (Owner landlord only)
  Future<Result<Property>> updateProperty(
    String id,
    Map<String, dynamic> data,
  ) async {
    final result = await _apiService.put(
      ApiConstants.propertyById(id),
      body: data,
      requireAuth: true,
    );

    if (result.isSuccess && result.data != null) {
      try {
        final respData = result.data is Map ? result.data['data'] : null;
        final propJson = respData is Map ? respData['property'] : null;
        if (propJson != null) {
          return Result.success(Property.fromJson(propJson));
        }
      } catch (e) {
        return Result.failure('Failed to parse updated property: $e');
      }
    }

    return Result.failure(
      result.error ?? 'Failed to update property',
      statusCode: result.statusCode,
    );
  }

  /// Delete property (Owner landlord only)
  Future<Result<bool>> deleteProperty(String id) async {
    final result = await _apiService.delete(
      ApiConstants.propertyById(id),
      requireAuth: true,
    );

    if (result.isSuccess) {
      return Result.success(true);
    }

    return Result.failure(
      result.error ?? 'Failed to delete property',
      statusCode: result.statusCode,
    );
  }

  /// Update availability (toggle available status)
  Future<Result<Property>> updateAvailability(
    String id,
    bool isAvailable,
  ) async {
    final result = await _apiService.patch(
      ApiConstants.propertyAvailability(id),
      body: {'isAvailable': isAvailable},
      requireAuth: true,
    );

    if (result.isSuccess && result.data != null) {
      try {
        final respData = result.data is Map ? result.data['data'] : null;
        final propJson = respData is Map ? respData['property'] : null;
        if (propJson != null) {
          return Result.success(Property.fromJson(propJson));
        }
      } catch (e) {
        return Result.failure('Failed to parse property response: $e');
      }
    }

    return Result.failure(
      result.error ?? 'Failed to update availability',
      statusCode: result.statusCode,
    );
  }

  Future<Result<Property>> updateStatus(String id, String status) async {
    final result = await _apiService.patch(
      ApiConstants.propertyStatus(id),
      body: {'status': status},
      requireAuth: true,
    );

    if (result.isSuccess && result.data is Map) {
      final data = result.data['data'];
      final property = data is Map ? data['property'] : null;
      if (property is Map<String, dynamic>) {
        return Result.success(Property.fromJson(property));
      }
    }
    return Result.failure(
      result.error ?? 'Failed to update listing status',
      statusCode: result.statusCode,
    );
  }

  /// Report a misleading or problematic property listing (authenticated)
  Future<Result<String>> reportProperty({
    required String propertyId,
    required String reason,
    String description = '',
  }) async {
    final result = await _apiService.post(
      ApiConstants.propertyReport(propertyId),
      body: {'reason': reason, 'description': description},
      requireAuth: true,
    );

    if (result.isSuccess) {
      final msg = result.data is Map && result.data['message'] != null
          ? result.data['message'].toString()
          : 'Report submitted successfully.';
      return Result.success(msg);
    }

    return Result.failure(
      result.error ?? 'Failed to submit report',
      statusCode: result.statusCode,
    );
  }
}
