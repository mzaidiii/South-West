import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Typography styles matching Figma Inter & SF Pro specs.
class AppTypography {
  AppTypography._();

  static const TextStyle welcomeHero = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.1,
    color: AppColors.brandOliveHeading,
  );

  static const TextStyle sheetHeading = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.1,
    color: AppColors.labelPrimary,
  );

  static const TextStyle screenTitle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 1.1,
    color: AppColors.labelPrimary,
  );

  static const TextStyle compactTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.1,
    color: AppColors.labelPrimary,
  );

  static const TextStyle tabLabel = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.1,
  );

  static const TextStyle buttonLabel = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 22 / 17,
    letterSpacing: -0.43,
  );

  static const TextStyle bodyRegular = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.1,
    color: AppColors.labelPrimary,
  );

  static const TextStyle bodySecondary = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 20 / 15,
    letterSpacing: -0.23,
    color: AppColors.textSecondaryAccessible,
  );

  static const TextStyle contactValue = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 20 / 17,
    letterSpacing: -0.43,
    color: AppColors.labelPrimary,
  );

  static const TextStyle legalText = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.15,
    color: AppColors.labelPrimary,
  );

  static const TextStyle legalLink = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.15,
    color: AppColors.legalLinkGreen,
    decoration: TextDecoration.underline,
    decorationColor: AppColors.legalLinkGreen,
  );

  static const TextStyle guestAction = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    height: 1.1,
    color: AppColors.textLink,
  );

  static const TextStyle errorCaption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.15,
    color: AppColors.textDangerAccessible,
  );

  static const TextStyle loadingCaption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 20 / 12,
    letterSpacing: -0.43,
    color: AppColors.textSecondaryAccessible,
  );
}
