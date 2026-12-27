import 'dart:convert';
import '../../../core/constants/api_constants.dart';
import '../../../core/services/api_service.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/utils/result.dart';
import '../../../core/utils/validators.dart';
import '../models/auth_response.dart';
import '../models/user_model.dart';

class OtpDispatchResult {
  final String message;
  final String? devOtp;

  const OtpDispatchResult({required this.message, this.devOtp});
}

class AuthService {
  final ApiService _apiService;
  final TokenStorage _tokenStorage;

  // Disabled: The app strictly communicates with the real MongoDB backend
  static bool enableOfflineMockFallback = false;

  AuthService({ApiService? apiService, required TokenStorage tokenStorage})
    : _apiService = apiService ?? ApiService(),
      _tokenStorage = tokenStorage;

  /// Step 1 of Phone-first Sign Up: send OTP to phone before registration
  Future<Result<OtpDispatchResult>> sendRegistrationOtp({
    required String phoneNumber,
  }) async {
    final normalizedPhone = Validators.normalizeEthiopianPhone(
      phoneNumber.trim(),
    );
    final result = await _apiService.post(
      ApiConstants.sendRegistrationOtp,
      body: {'phone': normalizedPhone, 'phoneNumber': normalizedPhone},
    );

    if (result.isSuccess) {
      final msg = result.data is Map && result.data['message'] != null
          ? result.data['message'].toString()
          : 'Verification code sent to $normalizedPhone';
      final data = result.data is Map ? result.data['data'] : null;
      final devOtp = data is Map ? data['devOtp']?.toString() : null;
      return Result.success(OtpDispatchResult(message: msg, devOtp: devOtp));
    }

    return Result.failure(
      result.error ?? 'Failed to send verification code',
      statusCode: result.statusCode,
    );
  }

  /// Step 2 of Phone-first Sign Up: verify 6-digit OTP and get phoneVerificationToken
  Future<Result<String>> verifyRegistrationOtp({
    required String phoneNumber,
    required String code,
  }) async {
    final normalizedPhone = Validators.normalizeEthiopianPhone(
      phoneNumber.trim(),
    );
    final result = await _apiService.post(
      ApiConstants.verifyRegistrationOtp,
      body: {
        'phone': normalizedPhone,
        'phoneNumber': normalizedPhone,
        'code': code.trim(),
      },
    );

    if (result.isSuccess && result.data != null) {
      final data = result.data is Map ? result.data['data'] : null;
      final token = data is Map
          ? data['phoneVerificationToken']?.toString()
          : null;
      if (token != null && token.isNotEmpty) {
        return Result.success(token);
      }
    }

    return Result.failure(
      result.error ?? 'Invalid or expired verification code',
      statusCode: result.statusCode,
    );
  }

  /// Register a new user with Phone + Password + Confirm Password (optional Email, City, Street)
  Future<Result<AuthResponse>> register({
    required String fullName,
    String? firstName,
    String? lastName,
    String? email,
    required String phoneNumber,
    required String password,
    String? confirmPassword,
    String? city,
    String? street,
    required UserRole role,
    String? phoneVerificationToken,
  }) async {
    final normalizedPhone = Validators.normalizeEthiopianPhone(
      phoneNumber.trim(),
    );
    final payload = <String, dynamic>{
      'fullName': fullName.trim(),
      if (firstName != null && firstName.trim().isNotEmpty)
        'firstName': firstName.trim(),
      if (lastName != null && lastName.trim().isNotEmpty)
        'lastName': lastName.trim(),
      'phone': normalizedPhone,
      'phoneNumber': normalizedPhone,
      'password': password,
      'confirmPassword': confirmPassword ?? password,
      'role': role.toApiString(),
      if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
      if (street != null && street.trim().isNotEmpty) 'street': street.trim(),
    };
    if (email != null && email.trim().isNotEmpty) {
      payload['email'] = email.trim().toLowerCase();
    }
    if (phoneVerificationToken != null && phoneVerificationToken.isNotEmpty) {
      payload['phoneVerificationToken'] = phoneVerificationToken;
    }

    final result = await _apiService.post(ApiConstants.register, body: payload);

    if (result.isSuccess && result.data != null) {
      final authResponse = AuthResponse.fromJson(result.data);
      // Do not persist session tokens on sign-up; user logs in explicitly on LoginScreen.
      return Result.success(authResponse);
    }

    return Result.failure(
      result.error ?? 'Registration failed',
      statusCode: result.statusCode,
    );
  }

  /// Verify registration OTP and activate account
  Future<Result<AuthResponse>> verifyOtp({
    required String phoneNumber,
    required String code,
  }) async {
    final normalizedPhone = Validators.normalizeEthiopianPhone(
      phoneNumber.trim(),
    );
    final result = await _apiService.post(
      ApiConstants.verifyOtp,
      body: {
        'phone': normalizedPhone,
        'phoneNumber': normalizedPhone,
        'code': code.trim(),
      },
    );

    if (result.isSuccess && result.data != null) {
      final authResponse = AuthResponse.fromJson(result.data);
      await _persistAuth(authResponse);
      return Result.success(authResponse);
    }

    return Result.failure(
      result.error ?? 'Invalid or expired OTP code',
      statusCode: result.statusCode,
    );
  }

  /// Resend OTP verification code
  Future<Result<OtpDispatchResult>> resendOtp({
    required String phoneNumber,
    String purpose = 'REGISTER',
  }) async {
    final normalizedPhone = Validators.normalizeEthiopianPhone(
      phoneNumber.trim(),
    );
    final result = await _apiService.post(
      ApiConstants.resendOtp,
      body: {
        'phone': normalizedPhone,
        'phoneNumber': normalizedPhone,
        'purpose': purpose,
      },
    );

    if (result.isSuccess) {
      final msg = result.data is Map && result.data['message'] != null
          ? result.data['message'].toString()
          : 'Verification code sent to $normalizedPhone';
      final data = result.data is Map ? result.data['data'] : null;
      final devOtp = data is Map ? data['devOtp']?.toString() : null;
      return Result.success(OtpDispatchResult(message: msg, devOtp: devOtp));
    }

    return Result.failure(
      result.error ?? 'Failed to resend code',
      statusCode: result.statusCode,
    );
  }

  /// Log in with Phone Number (or legacy Email) and Password
  Future<Result<AuthResponse>> login({
    String? phoneNumber,
    String? email,
    required String password,
    bool rememberMe = true,
  }) async {
    final rawPhone = phoneNumber?.trim() ?? '';
    final rawEmail = email?.trim() ?? '';
    final String identifier = rawPhone.isNotEmpty
        ? Validators.normalizeEthiopianPhone(rawPhone)
        : rawEmail.toLowerCase();

    final payload = <String, dynamic>{
      'identifier': identifier,
      if (rawPhone.isNotEmpty) 'phone': identifier,
      if (rawEmail.isNotEmpty) 'email': rawEmail.toLowerCase(),
      'password': password,
    };

    final result = await _apiService.post(ApiConstants.login, body: payload);

    if (result.isSuccess && result.data != null) {
      final authResponse = AuthResponse.fromJson(result.data);
      await _tokenStorage.setRememberMe(rememberMe);
      if (rememberMe && rawEmail.isNotEmpty) {
        await _tokenStorage.saveEmail(rawEmail);
      }
      if (rememberMe && rawPhone.isNotEmpty) {
        await _tokenStorage.savePhoneHint(rawPhone);
      }
      await _persistAuth(authResponse);
      return Result.success(authResponse);
    }

    return Result.failure(
      result.error ?? 'Invalid phone number or password',
      statusCode: result.statusCode,
    );
  }

  /// Request password reset OTP for Phone (or Email)
  Future<Result<OtpDispatchResult>> forgotPassword({
    String? phoneNumber,
    String? email,
  }) async {
    final payload = <String, dynamic>{};
    if (phoneNumber != null && phoneNumber.trim().isNotEmpty) {
      final normalized = Validators.normalizeEthiopianPhone(phoneNumber.trim());
      payload['phone'] = normalized;
      payload['phoneNumber'] = normalized;
    }
    if (email != null && email.trim().isNotEmpty) {
      payload['email'] = email.trim().toLowerCase();
    }

    final result = await _apiService.post(
      ApiConstants.forgotPassword,
      body: payload,
    );

    if (result.isSuccess) {
      String msg = 'Verification code sent to your phone number.';
      if (result.data is Map && result.data['message'] != null) {
        msg = result.data['message'].toString();
      }
      final data = result.data is Map ? result.data['data'] : null;
      final devOtp = data is Map ? data['devOtp']?.toString() : null;
      return Result.success(OtpDispatchResult(message: msg, devOtp: devOtp));
    }

    return Result.failure(
      result.error ?? 'Failed to send verification code',
      statusCode: result.statusCode,
    );
  }

  /// Reset password using phone + OTP
  Future<Result<String>> resetPassword({
    required String phoneNumber,
    required String code,
    required String newPassword,
  }) async {
    final normalized = Validators.normalizeEthiopianPhone(phoneNumber.trim());
    final result = await _apiService.post(
      ApiConstants.resetPassword,
      body: {
        'phone': normalized,
        'phoneNumber': normalized,
        'code': code.trim(),
        'newPassword': newPassword,
      },
    );

    if (result.isSuccess) {
      final msg = result.data is Map && result.data['message'] != null
          ? result.data['message'].toString()
          : 'Password reset successfully.';
      return Result.success(msg);
    }

    return Result.failure(
      result.error ?? 'Failed to reset password',
      statusCode: result.statusCode,
    );
  }

  /// Fetch currently authenticated user profile
  Future<Result<UserModel>> getCurrentUser() async {
    final result = await _apiService.get(ApiConstants.me, requireAuth: true);

    if (result.isSuccess && result.data != null) {
      final userMap = (result.data['user'] is Map<String, dynamic>)
          ? result.data['user'] as Map<String, dynamic>
          : (result.data['data'] is Map<String, dynamic>)
          ? result.data['data'] as Map<String, dynamic>
          : result.data as Map<String, dynamic>;

      final user = UserModel.fromJson(userMap);
      await _tokenStorage.saveUserJson(jsonEncode(user.toJson()));
      return Result.success(user);
    }

    // Only reuse cached user when genuinely offline; 401/403 must force logout
    if (result.statusCode == 401 || result.statusCode == 403) {
      await _tokenStorage.clearSession();
      return Result.failure(
        result.error ?? 'Session expired. Please log in again.',
        statusCode: result.statusCode,
      );
    }

    if (result.statusCode == null) {
      final cached = await _tokenStorage.getUserJson();
      if (cached != null && cached.isNotEmpty) {
        try {
          final decoded = jsonDecode(cached);
          return Result.success(UserModel.fromJson(decoded));
        } catch (_) {}
      }
    }

    return Result.failure(
      result.error ?? 'Session expired. Please log in again.',
      statusCode: result.statusCode,
    );
  }

  /// Update user profile details
  Future<Result<UserModel>> updateProfile({
    required String fullName,
    required String phoneNumber,
    String? profileImage,
    String? profileImagePublicId,
  }) async {
    final payload = <String, dynamic>{
      'fullName': fullName.trim(),
      'phoneNumber': phoneNumber.trim(),
    };
    if (profileImage != null) payload['profileImage'] = profileImage;
    if (profileImagePublicId != null) {
      payload['profileImagePublicId'] = profileImagePublicId;
    }

    final result = await _apiService.put(
      ApiConstants.profile,
      body: payload,
      requireAuth: true,
    );

    if (result.isSuccess && result.data != null) {
      final userMap = (result.data['user'] is Map<String, dynamic>)
          ? result.data['user'] as Map<String, dynamic>
          : (result.data['data'] is Map<String, dynamic>)
          ? result.data['data'] as Map<String, dynamic>
          : result.data as Map<String, dynamic>;

      final updatedUser = UserModel.fromJson(userMap);
      await _tokenStorage.saveUserJson(jsonEncode(updatedUser.toJson()));
      return Result.success(updatedUser);
    }

    // Fallback if offline
    if (enableOfflineMockFallback &&
        (result.statusCode == null || result.statusCode == 0)) {
      final cached = await _tokenStorage.getUserJson();
      if (cached != null) {
        final current = UserModel.fromJson(jsonDecode(cached));
        final updated = current.copyWith(
          fullName: fullName.trim(),
          phoneNumber: phoneNumber.trim(),
        );
        await _tokenStorage.saveUserJson(jsonEncode(updated.toJson()));
        return Result.success(updated);
      }
    }

    return Result.failure(
      result.error ?? 'Profile update failed',
      statusCode: result.statusCode,
    );
  }

  Future<Result<Map<String, String>>> uploadProfileImage(
    String filePath,
  ) async {
    final result = await _apiService.uploadImage(filePath);
    if (result.isSuccess && result.data is Map) {
      final data = result.data as Map;
      final url = data['url']?.toString() ?? '';
      final publicId = data['publicId']?.toString() ?? '';
      if (url.isNotEmpty && publicId.isNotEmpty) {
        return Result.success({'url': url, 'publicId': publicId});
      }
    }
    return Result.failure(
      result.error ?? 'Profile photo upload failed',
      statusCode: result.statusCode,
    );
  }

  Future<Result<UserModel>> updateAccountSettings({
    String? preferredLanguage,
    bool? showPhoneInListings,
    bool? showEmailInListings,
  }) async {
    final payload = <String, dynamic>{};
    if (preferredLanguage != null) {
      payload['preferredLanguage'] = preferredLanguage;
    }
    if (showPhoneInListings != null || showEmailInListings != null) {
      final privacySettings = <String, bool>{};
      if (showPhoneInListings != null) {
        privacySettings['showPhoneInListings'] = showPhoneInListings;
      }
      if (showEmailInListings != null) {
        privacySettings['showEmailInListings'] = showEmailInListings;
      }
      payload['privacySettings'] = privacySettings;
    }

    final result = await _apiService.put(
      ApiConstants.profile,
      body: payload,
      requireAuth: true,
    );
    if (result.isSuccess && result.data != null) {
      final response = result.data;
      final userMap = response['user'] is Map<String, dynamic>
          ? response['user'] as Map<String, dynamic>
          : response['data'] is Map<String, dynamic>
          ? (response['data']['user'] as Map<String, dynamic>? ??
                response['data'] as Map<String, dynamic>)
          : response as Map<String, dynamic>;
      final user = UserModel.fromJson(userMap);
      await _tokenStorage.saveUserJson(jsonEncode(user.toJson()));
      return Result.success(user);
    }
    return Result.failure(
      result.error ?? 'Account settings update failed',
      statusCode: result.statusCode,
    );
  }

  Future<Result<void>> deleteAccount(String currentPassword) async {
    final result = await _apiService.delete(
      ApiConstants.deleteAccount,
      body: {'currentPassword': currentPassword},
      requireAuth: true,
    );
    if (result.isSuccess) {
      await _tokenStorage.clearSession();
      return Result.success(null);
    }
    return Result.failure(
      result.error ?? 'Account deletion failed',
      statusCode: result.statusCode,
    );
  }

  /// Change password
  Future<Result<String>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final payload = {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    };

    final result = await _apiService.put(
      ApiConstants.changePassword,
      body: payload,
      requireAuth: true,
    );

    if (result.isSuccess) {
      String msg = 'Password updated successfully.';
      if (result.data is Map && result.data['message'] != null) {
        msg = result.data['message'].toString();
      }
      return Result.success(msg);
    }

    // Mock fallback
    if (enableOfflineMockFallback &&
        (result.statusCode == null || result.statusCode == 0)) {
      return Result.success(
        'Password updated successfully (Demo/Offline Mode)',
      );
    }

    return Result.failure(
      result.error ?? 'Failed to change password',
      statusCode: result.statusCode,
    );
  }

  /// Logout user and revoke active refresh token on backend
  Future<void> logout() async {
    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      await _apiService.post(
        ApiConstants.logout,
        body: refreshToken != null && refreshToken.isNotEmpty
            ? {'refreshToken': refreshToken}
            : null,
        requireAuth: true,
      );
    } catch (_) {
      // Ignore network errors on logout to ensure local logout always succeeds
    } finally {
      await _tokenStorage.clearSession();
    }
  }

  /// Helper to persist token & user
  Future<void> _persistAuth(AuthResponse response) async {
    if (response.token.isNotEmpty) {
      await _tokenStorage.saveToken(response.token);
    }
    if (response.refreshToken != null && response.refreshToken!.isNotEmpty) {
      await _tokenStorage.saveRefreshToken(response.refreshToken!);
    }
    await _tokenStorage.saveUserJson(jsonEncode(response.user.toJson()));
  }
}
