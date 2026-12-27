import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/result.dart';
import '../../properties/models/property.dart';

class FavoriteService {
  final ApiService _apiService;

  FavoriteService({ApiService? apiService}) : _apiService = apiService ?? ApiService();

  /// Retrieve all favorited properties for current user
  Future<Result<List<Property>>> getFavorites() async {
    final result = await _apiService.get(
      ApiConstants.favorites,
      requireAuth: true,
    );

    if (result.isSuccess && result.data != null) {
      try {
        final data = result.data is Map ? result.data['data'] : null;
        final rawList = data is Map
            ? (data['favorites'] ?? data['properties']) as List<dynamic>?
            : null;
        if (rawList != null) {
          final properties = rawList
              .whereType<Map<String, dynamic>>()
              .map((p) => Property.fromJson(p))
              .toList();
          return Result.success(properties);
        }
      } catch (e) {
        return Result.failure('Failed to parse favorites: $e');
      }
    }

    return Result.failure(result.error ?? 'Failed to load favorites', statusCode: result.statusCode);
  }

  /// Check if a property is favorited
  Future<Result<bool>> isFavorited(String propertyId) async {
    final result = await _apiService.get(
      ApiConstants.propertyFavorite(propertyId),
      requireAuth: true,
    );

    if (result.isSuccess && result.data != null) {
      try {
        final data = result.data is Map ? result.data['data'] : null;
        final isFav = data is Map ? data['isFavorited'] == true : false;
        return Result.success(isFav);
      } catch (e) {
        return Result.failure('Error checking favorite: $e');
      }
    }

    return Result.failure(result.error ?? 'Failed to check favorite status', statusCode: result.statusCode);
  }

  /// Add property to favorites
  Future<Result<void>> addFavorite(String propertyId) async {
    final result = await _apiService.post(
      ApiConstants.propertyFavorite(propertyId),
      requireAuth: true,
    );

    if (result.isSuccess) {
      return Result.success(null);
    }
    return Result.failure(result.error ?? 'Failed to add favorite', statusCode: result.statusCode);
  }

  /// Remove property from favorites
  Future<Result<void>> removeFavorite(String propertyId) async {
    final result = await _apiService.delete(
      ApiConstants.propertyFavorite(propertyId),
      requireAuth: true,
    );

    if (result.isSuccess) {
      return Result.success(null);
    }
    return Result.failure(result.error ?? 'Failed to remove favorite', statusCode: result.statusCode);
  }

  /// Toggle favorite status (convenience method)
  Future<Result<bool>> toggleFavorite(String propertyId, bool currentlyFavorited) async {
    if (currentlyFavorited) {
      final res = await removeFavorite(propertyId);
      if (res.isSuccess) return Result.success(false);
      return Result.failure(res.error ?? 'Failed to remove favorite');
    } else {
      final res = await addFavorite(propertyId);
      if (res.isSuccess) return Result.success(true);
      return Result.failure(res.error ?? 'Failed to add favorite');
    }
  }
}
