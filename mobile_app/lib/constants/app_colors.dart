import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  static const Color primaryIndigo = Color(0xFF4F46E5);
  static const Color royalPurple = Color(0xFF7C3AED);
  static const Color oceanBlue = Color(0xFF0EA5E9);
  static const Color turquoise = Color(0xFF14B8A6);
  static const Color emeraldGreen = Color(0xFF10B981);
  static const Color coralPink = Color(0xFFF43F5E);
  static const Color goldenAmber = Color(0xFFF59E0B);

  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkCard = Color(0xFF1E293B);

  static const Color primaryText = Color(0xFF1E293B);
  static const Color secondaryText = Color(0xFF64748B);
  static const Color darkPrimaryText = Color(0xFFF8FAFC);
  static const Color darkSecondaryText = Color(0xFF94A3B8);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [primaryIndigo, royalPurple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient oceanGradient = LinearGradient(
    colors: [primaryIndigo, oceanBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient smartMatchGradient = LinearGradient(
    colors: [royalPurple, coralPink],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient quoteGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFF43F5E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient ownerGradient = LinearGradient(
    colors: [turquoise, oceanBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient splashGradient = LinearGradient(
    colors: [Color(0xFF312E81), primaryIndigo, royalPurple, oceanBlue],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static Color matchScoreColor(int score) {
    if (score >= 90) return emeraldGreen;
    if (score >= 75) return oceanBlue;
    if (score >= 60) return goldenAmber;
    return coralPink;
  }
}
