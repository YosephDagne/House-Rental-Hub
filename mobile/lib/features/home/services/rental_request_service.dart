import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/result.dart';

class RentalRequestModel {
  final String id;
  final String userId;
  final String userName;
  final String title;
  final String description;
  final String propertyType;
  final String city;
  final String subCity;
  final double minBudget;
  final double maxBudget;
  final int bedrooms;
  final String contactPhone;
  final String status;
  final DateTime? createdAt;

  const RentalRequestModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.title,
    required this.description,
    required this.propertyType,
    required this.city,
    this.subCity = '',
    this.minBudget = 0,
    required this.maxBudget,
    this.bedrooms = 1,
    required this.contactPhone,
    this.status = 'ACTIVE',
    this.createdAt,
  });

  factory RentalRequestModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final userId = user is Map
        ? (user['id'] ?? user['_id'] ?? '').toString()
        : (user ?? '').toString();
    final userName = user is Map
        ? (user['fullName'] ?? 'Renter').toString()
        : 'Renter';

    return RentalRequestModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      userId: userId,
      userName: userName,
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      propertyType: (json['propertyType'] ?? 'APARTMENT').toString(),
      city: (json['city'] ?? '').toString(),
      subCity: (json['subCity'] ?? '').toString(),
      minBudget: (json['minBudget'] as num?)?.toDouble() ?? 0,
      maxBudget: (json['maxBudget'] as num?)?.toDouble() ?? 0,
      bedrooms: (json['bedrooms'] as num?)?.toInt() ?? 1,
      contactPhone: (json['contactPhone'] ?? '').toString(),
      status: (json['status'] ?? 'ACTIVE').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}

class RentalRequestService {
  final ApiService _apiService;

  RentalRequestService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  Future<Result<List<RentalRequestModel>>> getRequests({
    String? city,
    String? search,
    num? maxBudget,
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (city != null && city.isNotEmpty) 'city': city,
      if (search != null && search.isNotEmpty) 'search': search,
      if (maxBudget != null && maxBudget > 0) 'maxBudget': '$maxBudget',
    };
    final query = Uri(queryParameters: params).query;
    final res = await _apiService.get(
      '${ApiConstants.rentalRequests}?$query',
      requireAuth: false,
    );
    if (res.isSuccess && res.data is Map) {
      final data = (res.data as Map)['data'];
      final rawList = data is Map ? data['requests'] : null;
      if (rawList is List) {
        return Result.success(
          rawList
              .whereType<Map<String, dynamic>>()
              .map(RentalRequestModel.fromJson)
              .toList(),
        );
      }
    }
    return Result.failure(res.error ?? 'Failed to load rental requests.');
  }

  Future<Result<RentalRequestModel>> createRequest(
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiService.post(
      ApiConstants.rentalRequests,
      body: payload,
      requireAuth: true,
    );
    if (res.isSuccess && res.data is Map) {
      final data = (res.data as Map)['data'];
      if (data is Map && data['request'] is Map<String, dynamic>) {
        return Result.success(
          RentalRequestModel.fromJson(data['request'] as Map<String, dynamic>),
        );
      }
    }
    return Result.failure(res.error ?? 'Failed to post rental request.');
  }

  Future<Result<void>> deleteRequest(String id) async {
    final res = await _apiService.delete(
      ApiConstants.rentalRequestById(id),
      requireAuth: true,
    );
    if (res.isSuccess) return Result.success(null);
    return Result.failure(res.error ?? 'Failed to delete rental request.');
  }
}
