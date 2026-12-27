import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/services/api_service.dart';
import 'package:flutter_application_1/core/storage/token_storage.dart';
import 'package:flutter_application_1/features/auth/controllers/auth_controller.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/home/screens/agents_screen.dart';
import 'package:flutter_application_1/features/home/screens/community_screen.dart';
import 'package:flutter_application_1/features/properties/controllers/property_controller.dart';
import 'package:flutter_application_1/features/properties/services/property_service.dart';
import 'package:flutter_application_1/features/properties/widgets/property_form.dart';

class _MockPropertiesClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = jsonEncode({
      'success': true,
      'data': {
        'properties': [
          {
            '_id': 'prop_1',
            'title': 'Modern Bole Apartment',
            'description': 'Spacious 2 bedroom apartment in Bole.',
            'propertyType': 'APARTMENT',
            'listingType': 'RENT',
            'monthlyRent': 45000,
            'bedrooms': 2,
            'bathrooms': 2,
            'area': 120,
            'location': {
              'region': 'Addis Ababa',
              'city': 'Addis Ababa',
              'subCity': 'Bole',
            },
            'amenities': ['Wifi', 'Parking'],
            'images': [],
            'isAvailable': true,
            'status': 'ACTIVE',
            'landlord': {
              '_id': 'agent_1',
              'fullName': 'Abebe Bikila',
              'phoneNumber': '+251911223344',
            },
          },
          {
            '_id': 'prop_2',
            'title': 'Sarbet Executive Villa',
            'description': 'Bright family villa near Sarbet.',
            'propertyType': 'VILLA',
            'listingType': 'SALE',
            'monthlyRent': 28500000,
            'bedrooms': 4,
            'bathrooms': 3,
            'area': 280,
            'location': {
              'region': 'Addis Ababa',
              'city': 'Addis Ababa',
              'subCity': 'Sarbet',
            },
            'amenities': ['Parking'],
            'images': [],
            'isAvailable': true,
            'status': 'ACTIVE',
            'landlord': {
              '_id': 'agent_1',
              'fullName': 'Abebe Bikila',
              'phoneNumber': '+251911223344',
            },
          },
          {
            '_id': 'prop_3',
            'title': 'Adama Studio Loft',
            'description': 'Quiet furnished studio in Adama.',
            'propertyType': 'STUDIO',
            'listingType': 'RENT',
            'monthlyRent': 15000,
            'bedrooms': 1,
            'bathrooms': 1,
            'area': 45,
            'location': {
              'region': 'Oromia',
              'city': 'Adama',
              'subCity': 'Franko',
            },
            'amenities': ['Wifi'],
            'images': [],
            'isAvailable': true,
            'status': 'ACTIVE',
            'landlord': {
              '_id': 'agent_2',
              'fullName': 'Hana Tesfaye',
              'phoneNumber': '+251922334455',
            },
          },
        ],
        'total': 3,
        'page': 1,
        'pages': 1,
      },
    });
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

void main() {
  testWidgets(
    'PropertyForm advances through listing steps and submits for review',
    (tester) async {
      Map<String, dynamic>? submittedPayload;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(title: const Text('Post Property')),
            body: PropertyForm(
              isEditing: false,
              isSubmitting: false,
              initialContactName: 'Abebe Kebede',
              initialContactPhone: '+251911223344',
              onSubmit: (data) async {
                submittedPayload = data;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Post Property for Rent or Sale'), findsOneWidget);
      expect(find.text('1. Listing Type'), findsOneWidget);
      expect(find.text('2. Property Information'), findsNothing);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('2. Property Information'), findsOneWidget);

      // Fill Property Title & Description
      await tester.scrollUntilVisible(
        find.widgetWithText(TextFormField, 'Property Title *'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Property Title *'),
        'Modern 2BR Bole Suite',
      );
      await tester.scrollUntilVisible(
        find.widgetWithText(TextFormField, 'Detailed Description *'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Detailed Description *'),
        'Spacious modern apartment near Bole Airport with 24/7 security and water backup.',
      );
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('3. Location Details (Ethiopia)'), findsOneWidget);
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Pricing is its own step and includes rent period and advance months.
      expect(find.text('4. Pricing Information'), findsOneWidget);
      expect(find.text('Monthly Rental Price (ETB) *'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Monthly Rental Price (ETB) *'),
        '32000',
      );
      expect(find.text('Advance Months Required'), findsOneWidget);
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Photo step exposes upload and reorder controls without blocking drafts.
      expect(find.text('5. Property Images'), findsOneWidget);
      expect(find.text('PNG, JPG, JPEG up to 5MB each'), findsOneWidget);
      await tester.ensureVisible(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Contact is the final step and submits the listing for review.
      expect(find.text('Step 6 of 6'), findsOneWidget);
      final confirmFinder = find.text(
        'I confirm that the property information and photos provided are accurate.',
      );
      await tester.scrollUntilVisible(
        confirmFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.tap(confirmFinder);
      await tester.pump();

      final publishFinder = find.text('Submit for Review');
      await tester.scrollUntilVisible(
        publishFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(publishFinder);
      await tester.tap(publishFinder);
      await tester.pumpAndSettle();

      expect(submittedPayload, isNotNull);
      expect(submittedPayload!['title'], 'Modern 2BR Bole Suite');
      expect(submittedPayload!['monthlyRent'], 32000);
      expect(submittedPayload!['status'], 'PENDING_REVIEW');
      expect((submittedPayload!['price'] as Map)['advanceMonths'], 1);
      expect((submittedPayload!['location'] as Map)['city'], 'Addis Ababa');
      expect(
        (submittedPayload!['contactInfo'] as Map)['fullName'],
        'Abebe Kebede',
      );
    },
  );

  testWidgets(
    'AgentsScreen renders Find an Agent header, featured cards, and live search',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final tokenStorage = await TokenStorage.getInstance();
      final apiService = ApiService(client: _MockPropertiesClient());
      final authController = AuthController(
        authService: AuthService(
          apiService: apiService,
          tokenStorage: tokenStorage,
        ),
        tokenStorage: tokenStorage,
      );
      final propertyController = PropertyController(
        propertyService: PropertyService(apiService: apiService),
      );
      await propertyController.loadProperties(refresh: true);

      await tester.pumpWidget(
        MaterialApp(
          home: AgentsScreen(
            authController: authController,
            propertyController: propertyController,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Find an Agent'), findsOneWidget);
      expect(find.text('Connect with top real estate agents'), findsOneWidget);
      expect(find.text('Featured Agents'), findsOneWidget);
      expect(find.text('All Agents'), findsOneWidget);
      expect(find.text('Abebe Bikila'), findsWidgets);
      expect(find.text('2 Properties'), findsOneWidget);
      expect(find.text('1 Property'), findsOneWidget);

      // Search filters agents by city
      await tester.enterText(find.byType(TextField), 'Adama');
      await tester.pumpAndSettle();

      expect(find.text('Hana Tesfaye'), findsWidgets);
      expect(find.text('Abebe Bikila'), findsNothing);
    },
  );

  testWidgets(
    'CommunityScreen renders Room Sharing UI, filters, and Rental Requests tab',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final tokenStorage = await TokenStorage.getInstance();
      final apiService = ApiService(client: _MockPropertiesClient());
      final authController = AuthController(
        authService: AuthService(
          apiService: apiService,
          tokenStorage: tokenStorage,
        ),
        tokenStorage: tokenStorage,
      );
      final propertyController = PropertyController(
        propertyService: PropertyService(apiService: apiService),
      );
      await propertyController.loadProperties(refresh: true);

      await tester.pumpWidget(
        MaterialApp(
          home: CommunityScreen(
            authController: authController,
            propertyController: propertyController,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Community'), findsOneWidget);
      expect(find.text('Room Sharing'), findsOneWidget);
      expect(find.text('Rental Requests'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Private Room'), findsWidgets);
      expect(find.text('Shared Room'), findsOneWidget);
      expect(find.text('List Your Room'), findsOneWidget);
      expect(find.text('Modern Bole Apartment'), findsOneWidget);
      expect(find.text('View Details'), findsWidgets);

      // Switch to Rental Requests tab & tap Post Request as guest -> shows AuthRequiredSheet
      await tester.tap(find.text('Rental Requests'));
      await tester.pumpAndSettle();

      expect(find.text('Post Request'), findsWidgets);
      expect(find.text('No Rental Requests Yet'), findsOneWidget);

      await tester.tap(find.text('Post Request').first);
      await tester.pumpAndSettle();

      expect(find.text('Sign in to Post a Request'), findsOneWidget);
      expect(find.text('Sign In to Continue'), findsOneWidget);
      expect(find.text('Create Free Account'), findsOneWidget);
    },
  );
}
