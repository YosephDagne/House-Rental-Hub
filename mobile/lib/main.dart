import 'package:flutter/material.dart';
import 'l10n/app_localizations.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/controllers/auth_controller.dart';
import 'features/auth/screens/splash_screen.dart';
import 'features/auth/services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize secure storage and auth dependencies
  final tokenStorage = await TokenStorage.getInstance();
  final authService = AuthService(tokenStorage: tokenStorage);
  final authController = AuthController(
    authService: authService,
    tokenStorage: tokenStorage,
  );

  runApp(BetHomeApp(authController: authController));
}

class BetHomeApp extends StatelessWidget {
  final AuthController authController;

  const BetHomeApp({super.key, required this.authController});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: authController,
      builder: (context, _) {
        return MaterialApp(
          title: AppLocalizations.of(context)?.appTitle ?? 'BETORA Ethiopia',
          debugShowCheckedModeBanner: false,
          locale: authController.locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: authController.themeMode,
          home: SplashScreen(authController: authController),
        );
      },
    );
  }
}
