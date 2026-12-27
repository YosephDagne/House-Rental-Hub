import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/services/api_service.dart';
import 'package:flutter_application_1/core/storage/token_storage.dart';
import 'package:flutter_application_1/core/utils/validators.dart';
import 'package:flutter_application_1/features/auth/controllers/auth_controller.dart';
import 'package:flutter_application_1/features/auth/models/user_model.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';

/// Test HTTP Client returning mock API responses instantly
class MockHttpClient extends http.BaseClient {
  bool registrationVerified = true;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;

    if (path.contains('/api/auth/send-registration-otp')) {
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(
            jsonEncode({
              'success': true,
              'message': 'Verification code sent to +251911223344',
              'data': {'phone': '+251911223344'},
            }),
          ),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    if (path.contains('/api/auth/verify-registration-otp')) {
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(
            jsonEncode({
              'success': true,
              'message': 'Phone number verified successfully.',
              'data': {
                'phone': '+251911223344',
                'phoneVerificationToken': 'mock_phone_verified_jwt',
              },
            }),
          ),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    if (path.contains('/api/auth/register')) {
      final body = jsonEncode({
        'user': {
          'id': 'usr_new_1',
          'fullName': 'Hana Tesfaye',
          'phone': '+251911223344',
          'phoneNumber': '+251911223344',
          'role': 'TENANT',
          'isVerified': registrationVerified,
        },
        'token': registrationVerified ? 'jwt_mock_token_new' : '',
        'refreshToken': registrationVerified ? 'jwt_mock_refresh_new' : '',
        'message': 'Account created and verified successfully!',
      });
      return http.StreamedResponse(
        Stream.value(utf8.encode(body)),
        201,
        headers: {'content-type': 'application/json'},
      );
    }

    if (path.contains('/api/auth/login')) {
      final body = jsonEncode({
        'user': {
          'id': 'usr_tenant_1',
          'fullName': 'Abebe Kebede',
          'email': 'tenant@renthub.et',
          'phoneNumber': '+251911223344',
          'role': 'tenant',
          'isVerified': true,
        },
        'token': 'jwt_mock_token_tenant',
        'refreshToken': 'jwt_mock_refresh_1',
        'message': 'Welcome back!',
      });
      return http.StreamedResponse(
        Stream.value(utf8.encode(body)),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    if (path.contains('/api/auth/refresh')) {
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(
            jsonEncode({
              'success': true,
              'data': {
                'accessToken': 'jwt_mock_access_rotated',
                'refreshToken': 'jwt_mock_refresh_rotated',
                'user': {
                  'id': 'usr_tenant_1',
                  'fullName': 'Abebe Kebede',
                  'phoneNumber': '+251911223344',
                  'role': 'tenant',
                  'isVerified': true,
                },
              },
            }),
          ),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    if (path.contains('/api/auth/me')) {
      final authHeader = request.headers['Authorization'] ?? '';
      if (authHeader.contains('jwt_mock_access_rotated')) {
        return http.StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode({
                'success': true,
                'user': {
                  'id': 'usr_tenant_1',
                  'fullName': 'Abebe Kebede',
                  'phoneNumber': '+251911223344',
                  'role': 'tenant',
                  'isVerified': true,
                },
              }),
            ),
          ),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode({'message': 'Expired'}))),
        401,
        headers: {'content-type': 'application/json'},
      );
    }

    if (path.contains('/api/auth/logout')) {
      return http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode({'message': 'Logged out'}))),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    if (path.contains('/api/auth/account') && request.method == 'DELETE') {
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(jsonEncode({'success': true, 'message': 'Deleted'})),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    }

    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode({'error': 'Not found'}))),
      404,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TokenStorage.resetForTesting();
    SharedPreferences.setMockInitialValues({});
  });

  group('Validators Test', () {
    test('Ethiopian phone number validation', () {
      expect(Validators.validateEthiopianPhone('0912345678'), isNull);
      expect(Validators.validateEthiopianPhone('0712345678'), isNull);
      expect(Validators.validateEthiopianPhone('+251911223344'), isNull);
      expect(Validators.validateEthiopianPhone('+251711223344'), isNull);

      expect(Validators.validateEthiopianPhone(''), isNotNull);
      expect(Validators.validateEthiopianPhone('12345'), isNotNull);
      expect(Validators.validateEthiopianPhone('0812345678'), isNotNull);
      expect(Validators.validateEthiopianPhone('+1234567890'), isNotNull);
    });

    test('Email validation', () {
      expect(Validators.validateEmail('user@renthub.et'), isNull);
      expect(Validators.validateEmail('tenant@gmail.com'), isNull);
      expect(Validators.validateEmail('invalid-email'), isNotNull);
      expect(Validators.validateEmail(''), isNotNull);
    });

    test('Password and Confirm Password validation', () {
      expect(Validators.validatePassword('Password1'), isNull);
      expect(Validators.validatePassword('123456'), isNotNull); // too short & weak
      expect(Validators.validatePassword('password1'), isNotNull); // missing uppercase
      expect(Validators.validatePassword('PASSWORD1'), isNotNull); // missing lowercase
      expect(Validators.validatePassword('Password'), isNotNull); // missing digit
      expect(Validators.validateLoginPassword('123456'), isNull); // legacy login allowed
      expect(Validators.validateLoginPassword(''), isNotNull);
      expect(
        Validators.validateConfirmPassword('Password1', 'Password1'),
        isNull,
      );
      expect(Validators.validateConfirmPassword('pass1', 'pass2'), isNotNull);
    });
  });

  group('UserModel Serialization Test', () {
    test('Parses JSON correctly with role', () {
      final json = {
        'id': 'usr_123',
        'fullName': 'Abebe Kebede',
        'email': 'abebe@renthub.et',
        'phoneNumber': '+251911223344',
        'role': 'landlord',
        'isVerified': true,
      };

      final user = UserModel.fromJson(json);
      expect(user.id, 'usr_123');
      expect(user.fullName, 'Abebe Kebede');
      expect(user.role, UserRole.landlord);
      expect(user.isLandlord, isTrue);
      expect(user.isTenant, isFalse);
      expect(user.isAdmin, isFalse);
      expect(user.initials, 'AK');

      final serialized = user.toJson();
      expect(serialized['role'], 'LANDLORD');
      expect(serialized['fullName'], 'Abebe Kebede');
    });

    test('Persists preferred language and contact privacy settings', () {
      final user = UserModel.fromJson({
        'id': 'usr_456',
        'fullName': 'Hana Tesfaye',
        'phone': '+251911223344',
        'role': 'TENANT',
        'preferredLanguage': 'am',
        'privacySettings': {
          'showPhoneInListings': false,
          'showEmailInListings': true,
        },
      });

      expect(user.preferredLanguage, 'am');
      expect(user.showPhoneInListings, isFalse);
      expect(user.showEmailInListings, isTrue);
      expect(user.toJson()['privacySettings']['showEmailInListings'], isTrue);
    });
  });

  group('AuthController & AuthService Integration', () {
    test(
      'Login with API service sets authenticated status and token',
      () async {
        SharedPreferences.setMockInitialValues({});
        final storage = await TokenStorage.getInstance();
        final mockHttpClient = MockHttpClient();
        final apiService = ApiService(client: mockHttpClient);
        final authService = AuthService(
          apiService: apiService,
          tokenStorage: storage,
        );
        final controller = AuthController(
          authService: authService,
          tokenStorage: storage,
        );

        expect(controller.status, AuthStatus.initial);
        expect(controller.isAuthenticated, isFalse);

        final success = await controller.login(
          email: 'tenant@renthub.et',
          password: 'password123',
        );

        expect(success, isTrue);
        expect(controller.status, AuthStatus.authenticated);
        expect(controller.isAuthenticated, isTrue);
        expect(controller.currentUser?.role, UserRole.tenant);
        expect(controller.currentUser?.fullName, 'Abebe Kebede');

        // Verify token was stored
        final token = await storage.getToken();
        expect(token, 'jwt_mock_token_tenant');

        // Verify logout clears token and resets user
        await controller.logout();
        expect(controller.isAuthenticated, isFalse);
        expect(controller.currentUser, isNull);
        expect(await storage.hasToken(), isFalse);
      },
    );

    test('Remember me disabled keeps tokens only for the current process', () async {
      final storage = await TokenStorage.getInstance();
      await storage.setRememberMe(false);
      await storage.saveToken('temporary_access');
      await storage.saveRefreshToken('temporary_refresh');
      expect(await storage.hasToken(), isTrue);

      TokenStorage.resetForTesting();
      final restartedStorage = await TokenStorage.getInstance();
      expect(await restartedStorage.hasToken(), isFalse);
    });

    test(
      'Phone-first login normalizes Ethiopian phone number and authenticates',
      () async {
        SharedPreferences.setMockInitialValues({});
        final storage = await TokenStorage.getInstance();
        final apiService = ApiService(client: MockHttpClient());
        final authService = AuthService(
          apiService: apiService,
          tokenStorage: storage,
        );
        final controller = AuthController(
          authService: authService,
          tokenStorage: storage,
        );

        final success = await controller.login(
          phoneNumber: '911223344',
          password: 'password123',
        );

        expect(success, isTrue);
        expect(controller.isAuthenticated, isTrue);
        expect(controller.currentUser?.phoneNumber, '+251911223344');
      },
    );

    test(
      'Phone-first Sign Up OTP -> Register flow verifies and activates account',
      () async {
        SharedPreferences.setMockInitialValues({});
        final storage = await TokenStorage.getInstance();
        final apiService = ApiService(client: MockHttpClient());
        final authService = AuthService(
          apiService: apiService,
          tokenStorage: storage,
        );
        final controller = AuthController(
          authService: authService,
          tokenStorage: storage,
        );

        final otpSent = await controller.sendRegistrationOtp(
          phoneNumber: '911223344',
        );
        expect(otpSent, isTrue);

        final verifyToken = await controller.verifyRegistrationOtp(
          phoneNumber: '911223344',
          code: '123456',
        );
        expect(verifyToken, 'mock_phone_verified_jwt');

        final registered = await controller.register(
          fullName: 'Hana Tesfaye',
          phoneNumber: '+251911223344',
          password: 'password123',
          role: UserRole.tenant,
          phoneVerificationToken: verifyToken,
        );
        expect(registered, isTrue);
        // After sign-up, user must log in explicitly on the Login page.
        expect(controller.isAuthenticated, isFalse);
        expect(controller.currentUser, isNull);
        expect(await storage.hasToken(), isFalse);
      },
    );

    test(
      'Expired access token automatically refreshes using rotated refreshToken',
      () async {
        final storage = await TokenStorage.getInstance();
        await storage.saveToken('expired_access_token');
        await storage.saveRefreshToken('jwt_mock_refresh_1');

        final apiService = ApiService(client: MockHttpClient());
        final authService = AuthService(
          apiService: apiService,
          tokenStorage: storage,
        );
        final controller = AuthController(
          authService: authService,
          tokenStorage: storage,
        );

        final restored = await controller.checkAuthStatus();
        expect(restored, isTrue);
        expect(controller.isAuthenticated, isTrue);
        expect(await storage.getToken(), 'jwt_mock_access_rotated');
        expect(await storage.getRefreshToken(), 'jwt_mock_refresh_rotated');
      },
    );

    test(
      'Unverified registration does not authenticate or persist session tokens',
      () async {
        final storage = await TokenStorage.getInstance();
        final client = MockHttpClient()..registrationVerified = false;
        final authService = AuthService(
          apiService: ApiService(client: client),
          tokenStorage: storage,
        );
        final controller = AuthController(
          authService: authService,
          tokenStorage: storage,
        );

        final registered = await controller.register(
          fullName: 'Hana Tesfaye',
          phoneNumber: '+251911223344',
          password: 'password123',
          role: UserRole.tenant,
        );

        expect(registered, isTrue);
        expect(controller.isAuthenticated, isFalse);
        expect(controller.currentUser, isNull);
        expect(await storage.hasToken(), isFalse);
      },
    );

    test(
      'Language preference persists locally and account deletion clears session',
      () async {
        final storage = await TokenStorage.getInstance();
        final client = MockHttpClient();
        final authService = AuthService(
          apiService: ApiService(client: client),
          tokenStorage: storage,
        );
        final controller = AuthController(
          authService: authService,
          tokenStorage: storage,
        );

        await controller.setLocale(const Locale('am'));
        expect(controller.locale.languageCode, 'am');
        expect(await storage.getPreferredLanguage(), 'am');

        final loggedIn = await controller.login(
          phoneNumber: '911223344',
          password: 'password123',
        );
        expect(loggedIn, isTrue);

        final deleted = await controller.deleteAccount('password123');
        expect(deleted, isTrue);
        expect(controller.isAuthenticated, isFalse);
        expect(await storage.hasToken(), isFalse);
      },
    );

    test('ThemeMode persists across AuthController restarts', () async {
      TokenStorage.resetForTesting();
      SharedPreferences.setMockInitialValues({});
      final storage = await TokenStorage.getInstance();
      final client = MockHttpClient();
      final authService = AuthService(
        apiService: ApiService(client: client),
        tokenStorage: storage,
      );

      final controller1 = AuthController(
        authService: authService,
        tokenStorage: storage,
      );
      expect(controller1.themeMode, ThemeMode.light);

      controller1.setThemeMode(ThemeMode.dark);
      await Future<void>.delayed(Duration.zero);
      expect(await storage.getThemeMode(), 'dark');

      // Simulate restart with fresh AuthController reading same storage
      final controller2 = AuthController(
        authService: authService,
        tokenStorage: storage,
      );
      await controller2.checkAuthStatus();
      expect(controller2.themeMode, ThemeMode.dark);

      controller2.setThemeMode(ThemeMode.system);
      await Future<void>.delayed(Duration.zero);
      final controller3 = AuthController(
        authService: authService,
        tokenStorage: storage,
      );
      await controller3.checkAuthStatus();
      expect(controller3.themeMode, ThemeMode.system);
    });
  });
}
