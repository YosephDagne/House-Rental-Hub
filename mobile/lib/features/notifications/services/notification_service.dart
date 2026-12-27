import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/result.dart';
import '../models/notification_model.dart';

class NotificationService {
  final ApiService _apiService;

  NotificationService({ApiService? apiService}) : _apiService = apiService ?? ApiService();

  Future<Result<List<NotificationModel>>> getNotifications() async {
    final result = await _apiService.get(
      ApiConstants.notifications,
      requireAuth: true,
    );

    if (result.isSuccess && result.data != null) {
      try {
        final data = result.data is Map ? result.data['data'] : null;
        final list = data is Map ? data['notifications'] as List<dynamic>? : null;
        if (list != null) {
          final items = list
              .whereType<Map<String, dynamic>>()
              .map((n) => NotificationModel.fromJson(n))
              .toList();
          return Result.success(items);
        }
      } catch (e) {
        return Result.failure('Failed to parse notifications: $e');
      }
    }

    return Result.failure(result.error ?? 'Failed to load notifications', statusCode: result.statusCode);
  }

  Future<Result<void>> markAsRead(String id) async {
    final result = await _apiService.patch(
      ApiConstants.notificationRead(id),
      requireAuth: true,
    );
    if (result.isSuccess) return Result.success(null);
    return Result.failure(result.error ?? 'Failed to mark as read', statusCode: result.statusCode);
  }

  Future<Result<void>> markAllAsRead() async {
    final result = await _apiService.patch(
      ApiConstants.notificationsReadAll,
      requireAuth: true,
    );
    if (result.isSuccess) return Result.success(null);
    return Result.failure(result.error ?? 'Failed to mark all as read', statusCode: result.statusCode);
  }
}
