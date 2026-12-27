import 'package:flutter/material.dart';
import '../../../core/services/api_service.dart';
import '../../../core/storage/token_storage.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

enum AuthStatus { initial, authenticating, authenticated, unauthenticated }

class AuthController extends ChangeNotifier {
  final AuthService _authService;
  final TokenStorage _tokenStorage;

  UserModel? _currentUser;
  AuthStatus _status = AuthStatus.initial;
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;
  String? _devOtpCode;
  bool _rememberMe = true;
  String? _savedEmail;
  Locale _locale = const Locale('en');
  final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier<ThemeMode>(
    ThemeMode.light,
  );

  AuthController({
    required AuthService authService,
    required TokenStorage tokenStorage,
  }) : _authService = authService,
       _tokenStorage = tokenStorage {
    ApiService.onSessionExpired = handleSessionExpired;
  }

  /// Called automatically by ApiService when access & refresh tokens are expired/revoked.
  void handleSessionExpired() {
    if (_status == AuthStatus.unauthenticated && _currentUser == null) return;
    _currentUser = null;
    _status = AuthStatus.unauthenticated;
    _isLoading = false;
    _errorMessage = 'Your session expired. Please sign in again.';
    notifyListeners();
  }

  // Getters
  UserModel? get currentUser => _currentUser;
  AuthStatus get status => _status;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  String? get devOtpCode => _devOtpCode;
  bool get rememberMe => _rememberMe;
  String? get savedEmail => _savedEmail;
  Locale get locale => _locale;
  ThemeMode get themeMode => themeModeNotifier.value;

  Future<void> setLocale(Locale locale) async {
    if (locale.languageCode != 'en' && locale.languageCode != 'am') return;
    final normalizedLocale = Locale(locale.languageCode);
    if (_locale == normalizedLocale) return;
    _locale = normalizedLocale;
    notifyListeners();
    await _tokenStorage.setPreferredLanguage(locale.languageCode);
    if (_currentUser != null) {
      final result = await _authService.updateAccountSettings(
        preferredLanguage: locale.languageCode,
      );
      if (result.isSuccess && result.data != null) {
        _currentUser = result.data;
        notifyListeners();
      } else {
        _errorMessage =
            result.error ?? 'Language preference could not be synced.';
        notifyListeners();
      }
    }
  }

  void setThemeMode(ThemeMode mode) {
    if (themeModeNotifier.value == mode) return;
    themeModeNotifier.value = mode;
    notifyListeners();
    final key = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
    };
    _tokenStorage.setThemeMode(key);
  }

  void toggleTheme() {
    setThemeMode(
      themeModeNotifier.value == ThemeMode.light
          ? ThemeMode.dark
          : ThemeMode.light,
    );
  }

  void setRememberMe(bool value) {
    _rememberMe = value;
    notifyListeners();
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  /// Initial splash check to restore session if token exists
  Future<bool> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      _rememberMe = await _tokenStorage.getRememberMe();
      _savedEmail = await _tokenStorage.getSavedEmail();
      _locale = Locale(await _tokenStorage.getPreferredLanguage());
      final savedTheme = await _tokenStorage.getThemeMode();
      themeModeNotifier.value = switch (savedTheme) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      };

      final hasToken = await _tokenStorage.hasToken();
      if (!hasToken) {
        _status = AuthStatus.unauthenticated;
        _currentUser = null;
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final result = await _authService.getCurrentUser();
      if (result.isSuccess && result.data != null) {
        _currentUser = result.data;
        _locale = Locale(result.data!.preferredLanguage);
        await _tokenStorage.setPreferredLanguage(_locale.languageCode);
        _status = AuthStatus.authenticated;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        // Token invalid or expired
        await _tokenStorage.clearSession();
        _status = AuthStatus.unauthenticated;
        _currentUser = null;
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (_) {
      _status = AuthStatus.unauthenticated;
      _currentUser = null;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Log in with Phone Number (or legacy Email) and Password
  Future<bool> login({
    String? phoneNumber,
    String? email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    final result = await _authService.login(
      phoneNumber: phoneNumber,
      email: email,
      password: password,
      rememberMe: _rememberMe,
    );

    _isLoading = false;
    if (result.isSuccess && result.data != null) {
      _currentUser = result.data!.user;
      _status = AuthStatus.authenticated;
      _successMessage =
          result.data!.message ?? 'Welcome back, ${_currentUser!.fullName}!';
      notifyListeners();
      return true;
    } else {
      _errorMessage = result.error ?? 'Invalid phone number or password';
      notifyListeners();
      return false;
    }
  }

  /// Step 1 of Phone-first Sign Up: request OTP
  Future<bool> sendRegistrationOtp({required String phoneNumber}) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    _devOtpCode = null;
    notifyListeners();

    final result = await _authService.sendRegistrationOtp(
      phoneNumber: phoneNumber,
    );

    _isLoading = false;
    if (result.isSuccess && result.data != null) {
      _successMessage = result.data!.message;
      _devOtpCode = result.data!.devOtp;
      notifyListeners();
      return true;
    } else {
      _errorMessage = result.error ?? 'Failed to send verification code';
      notifyListeners();
      return false;
    }
  }

  /// Step 2 of Phone-first Sign Up: verify OTP and return token
  Future<String?> verifyRegistrationOtp({
    required String phoneNumber,
    required String code,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    final result = await _authService.verifyRegistrationOtp(
      phoneNumber: phoneNumber,
      code: code,
    );

    _isLoading = false;
    if (result.isSuccess && result.data != null) {
      _successMessage = 'Phone verified successfully!';
      notifyListeners();
      return result.data;
    } else {
      _errorMessage = result.error ?? 'Invalid verification code';
      notifyListeners();
      return null;
    }
  }

  /// Register
  Future<bool> register({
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
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    final result = await _authService.register(
      fullName: fullName,
      firstName: firstName,
      lastName: lastName,
      email: email,
      phoneNumber: phoneNumber,
      password: password,
      confirmPassword: confirmPassword ?? password,
      city: city,
      street: street,
      role: role,
      phoneVerificationToken: phoneVerificationToken,
    );

    _isLoading = false;
    if (result.isSuccess && result.data != null) {
      // Keep user unauthenticated after sign-up so they sign in on the Login page.
      _currentUser = null;
      _status = AuthStatus.unauthenticated;
      _successMessage =
          result.data!.message ?? 'Account created successfully! Please sign in.';
      notifyListeners();
      return true;
    } else {
      _errorMessage = result.error ?? 'Registration failed';
      notifyListeners();
      return false;
    }
  }

  /// Verify OTP code after registration
  Future<bool> verifyOtp({
    required String phoneNumber,
    required String code,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    final result = await _authService.verifyOtp(
      phoneNumber: phoneNumber,
      code: code,
    );

    _isLoading = false;
    if (result.isSuccess && result.data != null) {
      _currentUser = result.data!.user;
      _locale = Locale(_currentUser!.preferredLanguage);
      await _tokenStorage.setPreferredLanguage(_locale.languageCode);
      _status = AuthStatus.authenticated;
      _successMessage = result.data!.message ?? 'Account verified!';
      notifyListeners();
      return true;
    } else {
      _errorMessage = result.error ?? 'Invalid verification code';
      notifyListeners();
      return false;
    }
  }

  /// Resend OTP code
  Future<bool> resendOtp({
    required String phoneNumber,
    String purpose = 'REGISTER',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    final result = await _authService.resendOtp(
      phoneNumber: phoneNumber,
      purpose: purpose,
    );

    _isLoading = false;
    if (result.isSuccess && result.data != null) {
      _successMessage = result.data!.message;
      _devOtpCode = result.data!.devOtp;
      notifyListeners();
      return true;
    } else {
      _errorMessage = result.error ?? 'Failed to resend verification code';
      notifyListeners();
      return false;
    }
  }

  /// Forgot Password
  Future<bool> forgotPassword({String? phoneNumber, String? email}) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    _devOtpCode = null;
    notifyListeners();

    final result = await _authService.forgotPassword(
      phoneNumber: phoneNumber,
      email: email,
    );

    _isLoading = false;
    if (result.isSuccess && result.data != null) {
      _successMessage = result.data!.message;
      _devOtpCode = result.data!.devOtp;
      notifyListeners();
      return true;
    } else {
      _errorMessage = result.error ?? 'Failed to send verification code';
      notifyListeners();
      return false;
    }
  }

  /// Reset Password with Phone + OTP
  Future<bool> resetPassword({
    required String phoneNumber,
    required String code,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    final result = await _authService.resetPassword(
      phoneNumber: phoneNumber,
      code: code,
      newPassword: newPassword,
    );

    _isLoading = false;
    if (result.isSuccess) {
      _successMessage = result.data ?? 'Password reset successfully!';
      notifyListeners();
      return true;
    } else {
      _errorMessage = result.error ?? 'Failed to reset password';
      notifyListeners();
      return false;
    }
  }

  /// Update Profile
  Future<bool> updateProfile({
    required String fullName,
    required String phoneNumber,
    String? profileImage,
    String? profileImagePublicId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    final result = await _authService.updateProfile(
      fullName: fullName,
      phoneNumber: phoneNumber,
      profileImage: profileImage,
      profileImagePublicId: profileImagePublicId,
    );

    _isLoading = false;
    if (result.isSuccess && result.data != null) {
      _currentUser = result.data;
      _successMessage = 'Profile updated successfully!';
      notifyListeners();
      return true;
    } else {
      _errorMessage = result.error ?? 'Failed to update profile';
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, String>?> uploadProfileImage(String filePath) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    final result = await _authService.uploadProfileImage(filePath);
    _isLoading = false;
    if (result.isSuccess && result.data != null) {
      notifyListeners();
      return result.data;
    }
    _errorMessage = result.error ?? 'Profile photo upload failed.';
    notifyListeners();
    return null;
  }

  Future<bool> updateAccountSettings({
    bool? showPhoneInListings,
    bool? showEmailInListings,
  }) async {
    final result = await _authService.updateAccountSettings(
      showPhoneInListings: showPhoneInListings,
      showEmailInListings: showEmailInListings,
    );
    if (!result.isSuccess || result.data == null) {
      _errorMessage = result.error ?? 'Account settings update failed.';
      notifyListeners();
      return false;
    }
    _currentUser = result.data;
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  Future<bool> deleteAccount(String currentPassword) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    final result = await _authService.deleteAccount(currentPassword);
    _isLoading = false;
    if (!result.isSuccess) {
      _errorMessage = result.error ?? 'Account deletion failed.';
      notifyListeners();
      return false;
    }
    _currentUser = null;
    _status = AuthStatus.unauthenticated;
    _successMessage = 'Your account has been deleted.';
    notifyListeners();
    return true;
  }

  /// Change Password
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    final result = await _authService.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );

    _isLoading = false;
    if (result.isSuccess) {
      _successMessage = result.data ?? 'Password changed successfully!';
      notifyListeners();
      return true;
    } else {
      _errorMessage = result.error ?? 'Failed to change password';
      notifyListeners();
      return false;
    }
  }

  /// Logout
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    await _authService.logout();

    _currentUser = null;
    _status = AuthStatus.unauthenticated;
    _isLoading = false;
    _errorMessage = null;
    _successMessage = 'Logged out successfully.';
    notifyListeners();
  }
}
