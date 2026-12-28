import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/core/storage/token_storage.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/features/auth/controllers/auth_controller.dart';
import 'package:flutter_application_1/features/auth/screens/login_screen.dart';
import 'package:flutter_application_1/features/auth/screens/register_screen.dart';
import 'package:flutter_application_1/features/auth/screens/splash_screen.dart';
import 'package:flutter_application_1/features/auth/services/auth_service.dart';
import 'package:flutter_application_1/features/properties/controllers/property_controller.dart';
import 'package:flutter_application_1/features/favorites/screens/favorites_screen.dart';
import 'package:flutter_application_1/features/inquiries/screens/inquiries_screen.dart';
import 'package:flutter_application_1/features/notifications/screens/notifications_screen.dart';

void main() {
  setUp(() {
    TokenStorage.resetForTesting();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Test layout of LoginScreen', (tester) async {
    final storage = await TokenStorage.getInstance();
    final authController = AuthController(authService: AuthService(tokenStorage: storage), tokenStorage: storage);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: LoginScreen(authController: authController),
      ),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('Test layout of RegisterScreen', (tester) async {
    final storage = await TokenStorage.getInstance();
    final authController = AuthController(authService: AuthService(tokenStorage: storage), tokenStorage: storage);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: RegisterScreen(authController: authController),
      ),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('Test layout of SplashScreen', (tester) async {
    final storage = await TokenStorage.getInstance();
    final authController = AuthController(authService: AuthService(tokenStorage: storage), tokenStorage: storage);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        home: SplashScreen(
          authController: authController,
          autoNavigate: false,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('BETORA'), findsNothing);
    expect(find.text('Find your place. Make it home.'), findsNothing);
  });

  testWidgets('Test layout of FavoritesScreen', (tester) async {
    final storage = await TokenStorage.getInstance();
    final authController = AuthController(authService: AuthService(tokenStorage: storage), tokenStorage: storage);
    final propController = PropertyController();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: FavoritesScreen(authController: authController, propertyController: propController),
      ),
    );
    await tester.pump();
  });

  testWidgets('Test layout of InquiriesScreen', (tester) async {
    final storage = await TokenStorage.getInstance();
    final authController = AuthController(authService: AuthService(tokenStorage: storage), tokenStorage: storage);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: InquiriesScreen(authController: authController),
      ),
    );
    await tester.pump();
  });

  testWidgets('Test layout of NotificationsScreen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const NotificationsScreen(),
      ),
    );
    await tester.pump();
  });
}
