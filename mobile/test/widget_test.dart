import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/services/api_service.dart';
import 'package:flutter_application_1/core/storage/token_storage.dart';
import 'package:flutter_application_1/core/utils/validators.dart';
import 'package:flutter_application_1/l10n/app_localizations.dart';
import 'package:flutter_application_1/features/auth/controllers/auth_controller.dart';
import 'package:flutter_application_1/features/auth/screens/dashboard_screen.dart';
import 'package:flutter_application_1/features/auth/screens/login_screen.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/favorites/services/favorite_service.dart';
import 'package:flutter_application_1/features/home/screens/main_navigation_shell.dart';
import 'package:flutter_application_1/features/properties/controllers/property_controller.dart';
import 'package:flutter_application_1/features/properties/models/property.dart';
import 'package:flutter_application_1/features/properties/services/property_service.dart';

/// Mock HTTP client — returns auth + properties + favorites + admin responses
class MockHttpClient extends http.BaseClient {
  String loginRole = 'tenant';

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    if (path.contains('/api/favorites')) {
      final body = jsonEncode({
        'success': true,
        'data': {
          'properties': [
            {
              'id': 'prop_fav_1',
              'title': 'Saved Bole Residence',
              'description': 'Bright 2BR apartment in Bole.',
              'propertyType': 'APARTMENT',
              'listingType': 'RENT',
              'monthlyRent': 40000,
              'bedrooms': 2,
              'bathrooms': 2,
              'area': 110,
              'location': {'region': 'Addis Ababa', 'city': 'Addis Ababa', 'subCity': 'Bole'},
              'landlord': {'id': 'u1', 'fullName': 'Dawit T.', 'phoneNumber': '+251911000000'},
            },
          ],
          'total': 1,
          'page': 1,
          'totalPages': 1,
        },
      });
      return http.StreamedResponse(Stream.value(utf8.encode(body)), 200, headers: {'content-type': 'application/json'});
    }
    if (path.contains('/api/admin/dashboard')) {
      final body = jsonEncode({
        'success': true,
        'data': {
          'users': {'total': 12},
          'properties': {'total': 8, 'active': 7, 'pendingReview': 1},
          'inquiries': {'total': 5},
          'reports': {'total': 2, 'pending': 1},
        },
      });
      return http.StreamedResponse(Stream.value(utf8.encode(body)), 200, headers: {'content-type': 'application/json'});
    }
    if (path.contains('/api/admin/properties')) {
      final body = jsonEncode({
        'success': true,
        'data': {'properties': []},
      });
      return http.StreamedResponse(Stream.value(utf8.encode(body)), 200, headers: {'content-type': 'application/json'});
    }
    if (path.contains('/api/admin/users')) {
      final body = jsonEncode({
        'success': true,
        'data': {'users': []},
      });
      return http.StreamedResponse(Stream.value(utf8.encode(body)), 200, headers: {'content-type': 'application/json'});
    }
    if (path.contains('/api/admin/reports')) {
      final body = jsonEncode({
        'success': true,
        'data': {'reports': []},
      });
      return http.StreamedResponse(Stream.value(utf8.encode(body)), 200, headers: {'content-type': 'application/json'});
    }
    if (path.contains('/api/properties')) {
      final body = jsonEncode({
        'success': true,
        'data': {'properties': [], 'total': 0, 'page': 1, 'totalPages': 1},
      });
      return http.StreamedResponse(
        Stream.value(utf8.encode(body)),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    final body = jsonEncode({
      'user': {
        'id': 'usr_tenant_1',
        'fullName': 'Abebe Kebede',
        'email': 'tenant@renthub.et',
        'phoneNumber': '+251911223344',
        'role': loginRole,
        'isVerified': true,
      },
      'token': 'jwt_mock_token_tenant',
      'message': 'Welcome back!',
    });
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  testWidgets('BetHome Ethiopia Login Screen smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final tokenStorage = await TokenStorage.getInstance();
    final authService = AuthService(tokenStorage: tokenStorage);
    final authController = AuthController(
      authService: authService,
      tokenStorage: tokenStorage,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(authController: authController),
      ),
    );

    // Verify Phone + Password Login Screen matching BetHome design
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Sign in to your account to continue'), findsOneWidget);
    expect(find.text('+251'), findsOneWidget);
    expect(find.text('Phone Number'), findsOneWidget);
    expect(find.text('0/9'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);

    // Verify Ethiopian phone normalization helper
    expect(Validators.normalizeEthiopianPhone('911223344'), '+251911223344');
    expect(Validators.normalizeEthiopianPhone('0911223344'), '+251911223344');
    expect(Validators.normalizeEthiopianPhone('+251911223344'), '+251911223344');

    // Tapping Sign Up navigates to Verify Your Phone screen
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(find.text('Enter Your Phone'), findsOneWidget);
    expect(find.text('Enter your Number'), findsOneWidget);
    expect(
      find.text('Please enter your phone number to continue registration.'),
      findsOneWidget,
    );
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('DashboardScreen header and profile avatar are clickable', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    TokenStorage.resetForTesting();
    final tokenStorage = await TokenStorage.getInstance();
    final apiService = ApiService(client: MockHttpClient());
    final authService = AuthService(apiService: apiService, tokenStorage: tokenStorage);
    final authController = AuthController(
      authService: authService,
      tokenStorage: tokenStorage,
    );

    // Log in with mock data inside runAsync so platform/async IO completes cleanly
    await tester.runAsync(
      () => authController.login(email: 'tenant@renthub.et', password: 'password123'),
    );
    expect(authController.isAuthenticated, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          authController: authController,
          propertyController: PropertyController(
            propertyService: PropertyService(apiService: apiService),
          ),
          favoriteService: FavoriteService(apiService: apiService),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Verify redesigned Home screen sections render cleanly
    expect(find.text('Featured Listings'), findsOneWidget);
    expect(find.text('Recent Listings'), findsOneWidget);

    // Verify profile icon/avatar is present and tappable
    final personIconFinder = find.byIcon(Icons.person_outline);
    if (personIconFinder.evaluate().isNotEmpty) {
      await tester.tap(personIconFinder.first);
    } else {
      await tester.tap(find.byType(CircleAvatar).first);
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('My Profile'), findsOneWidget);
  });

  testWidgets('Guest users land directly on browse-first MainNavigationShell', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final tokenStorage = await TokenStorage.getInstance();
    final apiService = ApiService(client: MockHttpClient());
    final authService = AuthService(apiService: apiService, tokenStorage: tokenStorage);
    final authController = AuthController(
      authService: authService,
      tokenStorage: tokenStorage,
    );
    final propertyController = PropertyController(
      propertyService: PropertyService(apiService: apiService),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MainNavigationShell(
          authController: authController,
          propertyController: propertyController,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Verify Guest bottom nav items: Home, Community, Agents, Login
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Community'), findsOneWidget);
    expect(find.text('Agents'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Hello, Guest'), findsOneWidget);
    expect(find.text('Featured Listings'), findsOneWidget);
    expect(find.text('Recent Listings'), findsOneWidget);
  });

  test('PropertyListResponse and FavoriteService parse flat backend pagination and properties', () async {
    final parsed = PropertyListResponse.fromJson({
      'properties': [],
      'total': 42,
      'page': 2,
      'totalPages': 3,
    });
    expect(parsed.total, 42);
    expect(parsed.page, 2);
    expect(parsed.totalPages, 3);

    final favService = FavoriteService(apiService: ApiService(client: MockHttpClient()));
    final favRes = await favService.getFavorites();
    expect(favRes.isSuccess, isTrue);
    expect(favRes.data?.length, 1);
    expect(favRes.data?.first.title, 'Saved Bole Residence');
  });
}
