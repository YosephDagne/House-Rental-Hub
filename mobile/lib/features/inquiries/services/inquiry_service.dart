import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/result.dart';
import '../models/inquiry_model.dart';

class InquiryService {
  final ApiService _apiService;

  InquiryService({ApiService? apiService}) : _apiService = apiService ?? ApiService();

  /// Send inquiry or viewing appointment for a property
  Future<Result<InquiryModel>> sendInquiry({
    required String propertyId,
    required InquiryType type,
    required String message,
    required String contactPhone,
    String? contactEmail,
    DateTime? preferredViewingDate,
    String? preferredViewingTime,
  }) async {
    final payload = <String, dynamic>{
      'type': type.toApiString(),
      'message': message.trim(),
      'contactPhone': contactPhone.trim(),
      if (contactEmail != null && contactEmail.isNotEmpty) 'contactEmail': contactEmail.trim(),
      if (preferredViewingDate != null)
        'preferredViewingDate': preferredViewingDate.toIso8601String(),
      if (preferredViewingTime != null && preferredViewingTime.isNotEmpty)
        'preferredViewingTime': preferredViewingTime.trim(),
    };

    final result = await _apiService.post(
      ApiConstants.propertyInquiries(propertyId),
      body: payload,
      requireAuth: true,
    );

    if (result.isSuccess && result.data != null) {
      try {
        final data = result.data is Map ? result.data['data'] : null;
        final inquiryJson = data is Map ? data['inquiry'] : null;
        if (inquiryJson != null) {
          return Result.success(InquiryModel.fromJson(inquiryJson));
        }
      } catch (e) {
        return Result.failure('Failed to parse inquiry response: $e');
      }
    }

    return Result.failure(result.error ?? 'Failed to send inquiry', statusCode: result.statusCode);
  }

  /// Get inquiries (sent by user or received by landlord/agent)
  Future<Result<List<InquiryModel>>> getInquiries({String role = 'all'}) async {
    final result = await _apiService.get(
      '${ApiConstants.inquiries}?role=$role',
      requireAuth: true,
    );

    if (result.isSuccess && result.data != null) {
      try {
        final data = result.data is Map ? result.data['data'] : null;
        final list = data is Map ? data['inquiries'] as List<dynamic>? : null;
        if (list != null) {
          final inquiries = list
              .whereType<Map<String, dynamic>>()
              .map((i) => InquiryModel.fromJson(i))
              .toList();
          return Result.success(inquiries);
        }
      } catch (e) {
        return Result.failure('Failed to parse inquiries list: $e');
      }
    }

    return Result.failure(result.error ?? 'Failed to load inquiries', statusCode: result.statusCode);
  }

  /// Update inquiry status (accept, decline, complete) with optional reply message
  Future<Result<InquiryModel>> updateStatus({
    required String inquiryId,
    required InquiryStatus status,
    String? landlordReply,
  }) async {
    final payload = <String, dynamic>{
      'status': status.toApiString(),
      if (landlordReply != null && landlordReply.isNotEmpty) 'landlordReply': landlordReply.trim(),
    };

    final result = await _apiService.patch(
      ApiConstants.inquiryStatus(inquiryId),
      body: payload,
      requireAuth: true,
    );

    if (result.isSuccess && result.data != null) {
      try {
        final data = result.data is Map ? result.data['data'] : null;
        final inquiryJson = data is Map ? data['inquiry'] : null;
        if (inquiryJson != null) {
          return Result.success(InquiryModel.fromJson(inquiryJson));
        }
      } catch (e) {
        return Result.failure('Failed to parse updated inquiry: $e');
      }
    }

    return Result.failure(result.error ?? 'Failed to update inquiry status', statusCode: result.statusCode);
  }
}
