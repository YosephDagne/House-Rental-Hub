import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../controllers/auth_controller.dart';
import '../screens/login_screen.dart';
import '../screens/verify_phone_screen.dart';

/// Reusable optional-auth guard and friendly prompt sheet.
///
/// Guests can browse everything without logging in. When a guest taps an
/// account-dependent action (Post Property / Post Request, Favorite, Report,
/// Personal Dashboard, Edit/Delete), [requireAuth] displays this explanation
/// bottom sheet with Sign In and Create Account buttons, preserves the guest's
/// current browsing route, and automatically executes [onAuthenticated] as
/// soon as login or registration succeeds.
class AuthRequiredSheet {
  static Future<void> requireAuth(
    BuildContext context, {
    required AuthController authController,
    required String title,
    required String description,
    IconData icon = Icons.lock_outline_rounded,
    required Future<void> Function() onAuthenticated,
  }) async {
    if (authController.isAuthenticated) {
      await onAuthenticated();
      return;
    }

    final navigator = Navigator.of(context);
    final originRoute = ModalRoute.of(context);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final isDark = Theme.of(sheetCtx).brightness == Brightness.dark;
        final sheetBg = isDark ? AppColors.surfaceDark : Colors.white;
        final textPrimary =
            isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
        final textSecondary =
            isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

        void continueAfterAuth() {
          if (originRoute != null) {
            navigator.popUntil((route) => route == originRoute);
          } else {
            navigator.popUntil((route) => route.isFirst);
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            onAuthenticated();
          });
        }

        return Container(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: AppColors.primary, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Optional account • Quick verification',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      navigator.push(
                        MaterialPageRoute(
                          builder: (_) => LoginScreen(
                            authController: authController,
                            onAuthSuccess: continueAfterAuth,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.login_rounded, size: 20),
                    label: const Text(
                      'Sign In to Continue',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A5638),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      authController.clearMessages();
                      navigator.push(
                        MaterialPageRoute(
                          builder: (_) => VerifyPhoneScreen(
                            authController: authController,
                            onAuthSuccess: continueAfterAuth,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.person_add_outlined, size: 20),
                    label: const Text(
                      'Create Free Account',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1A5638),
                      side: const BorderSide(color: Color(0xFF1A5638)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => Navigator.pop(sheetCtx),
                  child: Text(
                    'Continue Browsing as Guest',
                    style: TextStyle(
                      color: textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
