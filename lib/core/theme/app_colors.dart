import 'package:flutter/material.dart';

/// MONEVA Dark Premium palette (Master Report Section 2.2).
abstract final class AppColors {
  // Dark mode (default)
  static const Color bgDark = Color(0xFF080B0D);
  static const Color surfacePrimaryDark = Color(0xFF121719);
  static const Color surfaceSecondaryDark = Color(0xFF1A2220);
  static const Color borderDark = Color(0xFF232C29);

  // Brand emerald accents
  static const Color emerald = Color(0xFF00D69A);
  static const Color emeraldSecondary = Color(0xFF008F6B);
  static const Color emeraldSoft = Color(0x1F00D69A);

  // Typography
  static const Color textPrimaryDark = Color(0xFFF5F7F6);
  static const Color textSecondaryDark = Color(0xFF89938F);

  // Semantic states
  static const Color warning = Color(0xFFE9AD50);
  static const Color warningSoft = Color(0x1FE9AD50);
  static const Color error = Color(0xFFE46D70);
  static const Color errorSoft = Color(0x1FE46D70);

  // Optional light mode maintaining MONEVA identity
  static const Color bgLight = Color(0xFFF4F7F6);
  static const Color surfacePrimaryLight = Color(0xFFFFFFFF);
  static const Color surfaceSecondaryLight = Color(0xFFEAF0EE);
  static const Color borderLight = Color(0xFFD6DFDC);
  static const Color textPrimaryLight = Color(0xFF0D1412);
  static const Color textSecondaryLight = Color(0xFF56635F);
}
