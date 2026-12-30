import 'package:flutter/material.dart';

/// Core color palette for PantryMate (green, cream, orange, and white).
abstract final class AppColors {
  static const forest = Color(0xFF24483D);
  static const forestDark = Color(0xFF18382F);
  static const forestSoft = Color(0xFF356455);
  static const sage = Color(0xFFE7EFE5);
  static const sageDeep = Color(0xFFD7E6D8);
  static const sageMuted = Color(0xFFD2DED5);

  static const cream = Color(0xFFF8F7F1);
  static const warmSand = Color(0xFFF3F0E4);
  static const border = Color(0xFFE9E8E0);
  static const borderStrong = Color(0xFFDFDDD3);
  static const white = Colors.white;

  static const orange = Color(0xFFE8894D);
  static const orangeSoft = Color(0xFFFFEEE2);
  static const orangeDark = Color(0xFFC96B31);

  static const leafSoft = Color(0xFFE3F2EA);
  static const leafDark = Color(0xFF216E4E);
  static const amberSoft = Color(0xFFFCF3DF);
  static const amberDark = Color(0xFF9C6B21);

  static const ink = Color(0xFF24352E);
  static const muted = Color(0xFF78837C);
  static const handle = Color(0xFFE4E5DF);
  static const error = Color(0xFFB54735);
  static const errorSoft = Color(0xFFFBEAE6);
}

/// Shared border radii for consistent rounded cards and controls.
abstract final class AppRadii {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double hero = 26;
  static const double sheet = 28;
  static const double pill = 30;
}

/// Soft elevation shadows tinted with forest green for a calm, layered feel.
abstract final class AppShadows {
  static List<BoxShadow> get tile => [
        BoxShadow(
          color: AppColors.forest.withOpacity(0.045),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get card => [
        BoxShadow(
          color: AppColors.forest.withOpacity(0.055),
          blurRadius: 20,
          offset: const Offset(0, 7),
        ),
      ];

  static List<BoxShadow> get hero => [
        BoxShadow(
          color: AppColors.forest.withOpacity(0.18),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ];

  static List<BoxShadow> get navBar => [
        BoxShadow(
          color: AppColors.forest.withOpacity(0.06),
          blurRadius: 16,
          offset: const Offset(0, -4),
        ),
      ];
}
