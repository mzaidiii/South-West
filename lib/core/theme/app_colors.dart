import 'package:flutter/material.dart';

/// Color tokens extracted strictly from Figma file `qvPaxuIaDzoSJTueZAc4qS`.
class AppColors {
  AppColors._();

  // Brand / Splash / Auth (5:10583, 5:10594)
  static const Color brandYellowBg = Color(0xFFFEF397);
  static const Color brandOliveHeading = Color(0xFF313221);
  static const Color tileAccentYellow = Color(0xFFFDE35B);
  static const Color tileAccentCoral = Color(0xFFDF7770);

  // Southwest Accessible Brand Tokens (5:11939, 5:10668, 5:11136)
  static const Color actionPrimary = Color(0xFF007D2C); // Southwest/Color/Action primary accessible
  static const Color textLink = Color(0xFF007D2C); // Southwest/Color/Text link accessible
  static const Color legalLinkGreen = Color(0xFF219653); // Terms/Privacy/Health Data Notice on auth screens
  static const Color textOnAction = Color(0xFFFFFFFF); // Southwest/Color/Text on action
  static const Color textSecondaryAccessible = Color(0xFF2E2E33); // Southwest/Color/Text secondary accessible
  static const Color textDangerAccessible = Color(0xFF9E1A1A); // Southwest/Color/Text danger accessible

  // OTP Error Accent (5:11136 screenshot: soft rose fill + red border)
  static const Color errorSurface = Color(0xFFFFECEC);
  static const Color errorBorder = Color(0xFFE53935);

  // Surfaces & Neutrals
  static const Color backgroundPrimary = Color(0xFFFFFFFF);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color labelPrimary = Color(0xFF000000);
  static const Color labelSecondary = Color(0x993C3C43); // #3C3C4399
  static const Color labelVibrantSecondary = Color(0xFF727272);
  static const Color labelVibrantControlsPrimary = Color(0xFF1A1A1A);
  static const Color labelVibrantQuaternary = Color(0xFFD9D9D9);
  static const Color gray2 = Color(0xFFAEAEB2);
  static const Color gray5 = Color(0xFFE5E5EA);
  static const Color separatorVibrant = Color(0xFFE6E6E6);
  static const Color fillTertiary = Color(0x1F767680); // #7676801F
  static const Color fillVibrantTertiary = Color(0xFFEDEDED);
  static const Color disabledButtonBg = Color(0xFFEDEDED);
  static const Color disabledButtonText = Color(0xFFB5B5BA);

  // Store Locator tokens (398:84122)
  static const Color fillSecondary = Color(0x29787880); // #78788029 search bar
  static const Color cardBorder = Color(0xFFE5E5EB); // #E5E5EB
  static const Color buttonOutlineBorder = Color(0xFFC7C7CC); // #C7C7CC
  static const Color successBannerBg = Color(0xFFECF6EA); // #ECF6EA
}
