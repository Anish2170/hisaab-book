import 'package:flutter/material.dart';

/// App color palette for HisaabBook
///
/// Design identity: "Royal Teal & Champagne"
/// - Deep teal primary (trust, money, calm)
/// - Champagne gold accent (premium, warm)
/// - Warm ivory neutrals in light mode, midnight-teal in dark mode
class AppColors {
  AppColors._();

  // Primary Palette — Royal Teal
  static const Color primaryDark = Color(0xFF115E59); // Deep Teal
  static const Color primary = Color(0xFF0F766E); // Rich Teal
  static const Color primaryLight = Color(0xFF0D9488); // Bright Teal
  static const Color primarySurface = Color(0xFFCCFBF1); // Pale Mint

  // Accent / Secondary — Champagne Gold
  static const Color accent = Color(0xFFB45309); // Deep Gold
  static const Color accentLight = Color(0xFFFBBF24); // Champagne
  static const Color accentSurface = Color(0xFFFDF6E9); // Warm Cream
  static const Color secondary = Color(0xFF0D9488); // Bright Teal

  // Semantic Colors
  static const Color success = Color(0xFF15803D); // Emerald Green
  static const Color successLight = Color(0xFF4ADE80);
  static const Color successSurface = Color(0xFFF0FDF4);

  static const Color warning = Color(0xFFEA580C); // Burnt Orange
  static const Color warningLight = Color(0xFFFB923C);
  static const Color warningDark = Color(0xFF9A3412);
  static const Color warningSurface = Color(0xFFFFF7ED);

  static const Color danger = Color(0xFFDC2626); // Ruby Red
  static const Color dangerLight = Color(0xFFF87171);
  static const Color dangerSurface = Color(0xFFFEF2F2);

  static const Color info = Color(0xFF0369A1); // Ocean Blue
  static const Color infoLight = Color(0xFF38BDF8);
  static const Color infoSurface = Color(0xFFF0F9FF);

  // Neutrals - Light Theme (warm ivory / stone)
  static const Color backgroundLight = Color(0xFFF7F6F3);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color dividerLight = Color(0xFFE7E4DE);
  static const Color textPrimaryLight = Color(0xFF1C1917); // Warm Ink
  static const Color textSecondaryLight = Color(0xFF57534E);
  static const Color textTertiaryLight = Color(0xFF8D887F);

  // Neutrals - Dark Theme (midnight teal)
  static const Color backgroundDark = Color(0xFF0B1210);
  static const Color surfaceDark = Color(0xFF101815);
  static const Color cardDark = Color(0xFF16211D);
  static const Color dividerDark = Color(0xFF25312D);
  static const Color textPrimaryDark = Color(0xFFF2F5F3);
  static const Color textSecondaryDark = Color(0xFF9CA8A2);
  static const Color textTertiaryDark = Color(0xFF62706A);

  // Gradient Presets
  static const List<Color> primaryGradient = [
    Color(0xFF0D9488),
    Color(0xFF134E4A),
  ];

  static const List<Color> accentGradient = [
    Color(0xFFFBBF24),
    Color(0xFFB45309),
  ];

  static const List<Color> successGradient = [
    Color(0xFF4ADE80),
    Color(0xFF15803D),
  ];

  static const List<Color> dangerGradient = [
    Color(0xFFF87171),
    Color(0xFFDC2626),
  ];

  static const List<Color> cardGradient1 = [
    Color(0xFF0D9488),
    Color(0xFF134E4A),
  ];

  static const List<Color> cardGradient2 = [
    Color(0xFFFBBF24),
    Color(0xFFB45309),
  ];

  static const List<Color> cardGradient3 = [
    Color(0xFF38BDF8),
    Color(0xFF0369A1),
  ];

  static const List<Color> cardGradient4 = [
    Color(0xFFFB7185),
    Color(0xFF9F1239),
  ];

  static const List<Color> cardGradient5 = [
    Color(0xFFA78BFA),
    Color(0xFF6D28D9),
  ];
}
