import 'package:flutter/material.dart';

/// Single source of truth for BETORA Mobile colors.
/// Matches the unified charcoal-forest dark palette and crisp soft-neutral
/// light palette used across BETORA Mobile & Admin.
class AppColors {
  // Brand Palette
  static const Color primary = Color(0xFF1A5638); // BETORA forest green
  static const Color primaryLight = Color(0xFF48C785); // Mint-emerald highlight
  static const Color primaryDark = Color(0xFF14432C); // Deep forest green
  static const Color primarySoft = Color(0xFFEAF3EE); // Soft mint tint (light)
  static const Color primarySoftDark = Color(0xFF17271E); // Soft tint (dark)

  // Secondary brand anchor (kept for semantic accents & legacy call sites)
  static const Color navy = Color(0xFF1A5638);
  static const Color darkNavy = Color(0xFF102A3A);

  // Accent Gold
  static const Color secondary = Color(0xFFF0A44B);
  static const Color secondaryLight = Color(0xFFF7C07D);
  static const Color secondarySoft = Color(0xFFFEF4E6);

  // Unified Light Neutrals
  static const Color backgroundLight = Color(0xFFF4F6F5);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFDFE6E2);

  // Unified Dark Neutrals (charcoal-forest — NO navy blue mismatch)
  static const Color backgroundDark = Color(0xFF0D110F);
  static const Color surfaceDark = Color(0xFF151B18);
  static const Color cardDark = Color(0xFF1A211D);
  static const Color borderDark = Color(0xFF26302B);

  // Typography
  static const Color textPrimaryLight = Color(0xFF0F172A);
  static const Color textSecondaryLight = Color(0xFF475569);
  static const Color textMutedLight = Color(0xFF64748B);

  static const Color textPrimaryDark = Color(0xFFF1F5F2);
  static const Color textSecondaryDark = Color(0xFFB6C2BA);
  static const Color textMutedDark = Color(0xFF849389);

  // Status & Feedback
  static const Color success = Color(0xFF16A36A);
  static const Color warning = Color(0xFFF0A44B);
  static const Color error = Color(0xFFDC4545);
  static const Color info = Color(0xFF1A5638);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF14432C),
      Color(0xFF1A5638),
    ],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF102D1F),
      Color(0xFF1A5638),
    ],
  );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFFF0A44B),
      Color(0xFFD98A2B),
    ],
  );
}
