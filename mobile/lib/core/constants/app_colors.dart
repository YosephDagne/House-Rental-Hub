import 'package:flutter/material.dart';

class AppColors {
  // BetHome Ethiopia Brand Palette
  static const Color navy = Color(0xFF173B50); // Primary navy
  static const Color darkNavy = Color(0xFF102A3A); // Dark navy
  static const Color primary = Color(0xFF16A36A); // Primary green
  static const Color primaryLight = Color(0xFF22C58B);
  static const Color primaryDark = Color(0xFF102A3A); // Dark navy anchor
  static const Color primarySoft = Color(0xFFE8F7F0);

  // Accent Gold
  static const Color secondary = Color(0xFFF0A44B);
  static const Color secondaryLight = Color(0xFFF7C07D);
  static const Color secondarySoft = Color(0xFFFEF4E6);

  // Neutral tones
  static const Color backgroundLight = Color(0xFFF6F8FA);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFFFFFFF);

  static const Color backgroundDark = Color(0xFF0B1C27);
  static const Color surfaceDark = Color(0xFF102A3A);
  static const Color cardDark = Color(0xFF153447);

  // Typography & Borders
  static const Color textPrimaryLight = Color(0xFF102A3A);
  static const Color textSecondaryLight = Color(0xFF64748B);
  static const Color textMutedLight = Color(0xFF94A3B8);

  static const Color textPrimaryDark = Color(0xFFF6F8FA);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color textMutedDark = Color(0xFF64748B);

  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color borderDark = Color(0xFF23475E);

  // Status & Feedback
  static const Color success = Color(0xFF16A36A);
  static const Color warning = Color(0xFFF0A44B);
  static const Color error = Color(0xFFDC4545);
  static const Color info = Color(0xFF173B50);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF173B50),
      Color(0xFF16A36A),
    ],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF102A3A),
      Color(0xFF173B50),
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
