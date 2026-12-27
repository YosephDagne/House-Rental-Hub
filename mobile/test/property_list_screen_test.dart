import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/storage/token_storage.dart';
import 'package:flutter_application_1/features/auth/controllers/auth_controller.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/properties/controllers/property_controller.dart';
import 'package:flutter_application_1/features/properties/models/property.dart';
import 'package:flutter_application_1/features/properties/screens/property_details_screen.dart';
import 'package:flutter_application_1/features/properties/screens/property_list_screen.dart';

void main() {
  testWidgets(
    'PropertyListScreen renders Search UI and opens Filters screen',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final tokenStorage = await TokenStorage.getInstance();
      final authService = AuthService(tokenStorage: tokenStorage);
      final authController = AuthController(
        authService: authService,
        tokenStorage: tokenStorage,
      );
      final propertyController = PropertyController();

      await tester.pumpWidget(
        MaterialApp(
          home: PropertyListScreen(
            propertyController: propertyController,
            authController: authController,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Search'), findsOneWidget);
      expect(find.text('Results'), findsOneWidget);
      expect(find.text('Filter'), findsOneWidget);
      expect(
        find.text('Type a keyword to search or tap the icon to filter.'),
        findsOneWidget,
      );

      // Tap Filter button to open PropertyFiltersScreen
      await tester.tap(find.text('Filter'));
      await tester.pumpAndSettle();

      expect(find.text('Filters'), findsOneWidget);
      expect(find.text('Reset'), findsOneWidget);
      expect(find.text('Price Range'), findsOneWidget);
      expect(find.text('Apply Filters'), findsOneWidget);
    },
  );

  testWidgets(
    'Property details expose owner verification, counters, and contact actions',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final tokenStorage = await TokenStorage.getInstance();
      final authController = AuthController(
        authService: AuthService(tokenStorage: tokenStorage),
        tokenStorage: tokenStorage,
      );
      final propertyController = PropertyController();
      const property = Property(
        id: 'listing-1',
        landlordId: 'owner-1',
        landlord: LandlordSummary(
          id: 'owner-1',
          fullName: 'Hana Owner',
          email: '',
          phoneNumber: '+251911223344',
          role: 'LANDLORD',
          isVerified: true,
          isIdentityVerified: true,
        ),
        title: 'Bole Apartment',
        description: 'Sunny apartment near shops and transport.',
        propertyType: PropertyType.apartment,
        monthlyRent: 32000,
        location: PropertyLocation(
          region: 'Addis Ababa',
          city: 'Addis Ababa',
          landmark: 'Edna Mall',
        ),
        bedrooms: 2,
        bathrooms: 1,
        area: 90,
        contactName: 'Hana Owner',
        contactPhone: '+251911223344',
        viewCount: 18,
        contactCount: 4,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PropertyDetailsScreen(
            property: property,
            propertyController: propertyController,
            authController: authController,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Identity verified'), findsOneWidget);
      expect(find.text('18 views'), findsOneWidget);
      expect(find.text('4 contacts'), findsOneWidget);
      expect(find.text('Near Edna Mall'), findsOneWidget);
      expect(find.byTooltip('Share listing'), findsOneWidget);
      expect(find.byTooltip('Call Owner (+251911223344)'), findsOneWidget);
    },
  );
}
