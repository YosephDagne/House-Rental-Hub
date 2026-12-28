import 'package:flutter/material.dart';

/// Official BETORA Golden Brand Identity.
/// - Primary Gold:   #C89B3C
/// - Deep Gold:      #A87920
/// - Soft Champagne: #F3E5C2
/// - Light BG:       #FAF9F6 (Warm Ivory)
/// - Dark BG:        #191919 (Dark Charcoal)
/// - Dark Surface:   #292929
/// - White:          #FFFFFF
class AppColors {
  // Official Brand Palette
  static const Color primary = Color(0xFFC89B3C); // Primary Gold
  static const Color primaryLight = Color(0xFFE3BF6E); // Luminous Gold (dark highlights)
  static const Color primaryDark = Color(0xFFA87920); // Deep Gold (hover/pressed)
  static const Color primarySoft = Color(0xFFF3E5C2); // Soft Champagne
  static const Color primarySoftDark = Color(0xFF332B1B); // Subtle gold tint on dark
  static const Color onPrimary = Color(0xFF191919); // Dark charcoal text on gold

  // Secondary brand anchor (kept for legacy references)
  static const Color navy = Color(0xFFC89B3C);
  static const Color darkNavy = Color(0xFF191919);

  // Accent Champagne / Warm Gold
  static const Color secondary = Color(0xFFA87920);
  static const Color secondaryLight = Color(0xFFF3E5C2);
  static const Color secondarySoft = Color(0xFFF3E5C2);

  // Light Theme Foundation (Warm Ivory + White)
  static const Color backgroundLight = Color(0xFFFAF9F6);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE5DFD2);

  // Dark Theme Foundation (Dark Charcoal)
  static const Color backgroundDark = Color(0xFF191919);
  static const Color surfaceDark = Color(0xFF292929);
  static const Color cardDark = Color(0xFF292929);
  static const Color borderDark = Color(0xFF3A3A3A);

  // Typography
  static const Color textPrimaryLight = Color(0xFF191919);
  static const Color textSecondaryLight = Color(0xFF4A453C);
  static const Color textMutedLight = Color(0xFF6B6559);

  static const Color textPrimaryDark = Color(0xFFFAF9F6);
  static const Color textSecondaryDark = Color(0xFFD5D1C8);
  static const Color textMutedDark = Color(0xFFA39E93);

  // Distinct Semantic Status Colors (separate from Brand Gold)
  static const Color success = Color(0xFF16A36A);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color info = Color(0xFF0284C7);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFA87920),
      Color(0xFFC89B3C),
    ],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF191919),
      Color(0xFF292929),
    ],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFC89B3C),
      Color(0xFFA87920),
    ],
  );
}
