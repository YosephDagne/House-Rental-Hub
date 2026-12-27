import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/result.dart';

class AgentDirectoryItem {
  final String id;
  final String fullName;
  final String phone;
  final String email;
  final String? profileImage;
  final String role;
  final String agencyName;
  final String city;
  final bool isVerified;
  final bool isIdentityVerified;
  final int activeListings;
  final int totalViews;
  final List<String> specializations;

  const AgentDirectoryItem({
    required this.id,
    required this.fullName,
    required this.phone,
    this.email = '',
    this.profileImage,
    required this.role,
    this.agencyName = '',
    this.city = 'Addis Ababa',
    this.isVerified = false,
    this.isIdentityVerified = false,
    this.activeListings = 0,
    this.totalViews = 0,
    this.specializations = const [],
  });

  factory AgentDirectoryItem.fromJson(Map<String, dynamic> json) {
    return AgentDirectoryItem(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      fullName: (json['fullName'] ?? 'Agent').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      profileImage: json['profileImage']?.toString(),
      role: (json['role'] ?? 'AGENT').toString(),
      agencyName: (json['agencyName'] ?? '').toString(),
      city: (json['city'] ?? 'Addis Ababa').toString(),
      isVerified: json['isVerified'] == true,
      isIdentityVerified: json['isIdentityVerified'] == true,
      activeListings: (json['activeListings'] as num?)?.toInt() ?? 0,
      totalViews: (json['totalViews'] as num?)?.toInt() ?? 0,
      specializations:
          (json['specializations'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

class AgentDirectoryService {
  final ApiService _apiService;

  AgentDirectoryService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  Future<Result<List<AgentDirectoryItem>>> getAgents({
    String? search,
    String? city,
    int page = 1,
    int limit = 30,
  }) async {
    final params = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
    };
    final query = Uri(queryParameters: params).query;
    final res = await _apiService.get(
      '${ApiConstants.agents}?$query',
      requireAuth: false,
    );
    if (res.isSuccess && res.data is Map) {
      final data = (res.data as Map)['data'];
      final raw = data is Map ? data['agents'] : null;
      if (raw is List) {
        return Result.success(
          raw
              .whereType<Map<String, dynamic>>()
              .map(AgentDirectoryItem.fromJson)
              .toList(),
        );
      }
    }
    return Result.failure(res.error ?? 'Failed to load agents.');
  }
}
