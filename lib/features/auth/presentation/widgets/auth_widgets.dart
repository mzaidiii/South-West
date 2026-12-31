import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';

/// Shared pill button matching Figma `Button - Content Area` (5:10594, 5:10668).
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isSecondary = false,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isSecondary;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !isLoading;

    final Color backgroundColor;
    final Color foregroundColor;

    if (isSecondary) {
      backgroundColor = AppColors.fillVibrantTertiary;
      foregroundColor = enabled
          ? AppColors.actionPrimary
          : AppColors.disabledButtonText;
    } else {
      backgroundColor = enabled
          ? AppColors.actionPrimary
          : AppColors.disabledButtonBg;
      foregroundColor = enabled
          ? AppColors.textOnAction
          : AppColors.disabledButtonText;
    }

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: Center(
            child: isLoading
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: foregroundColor,
                    ),
                  )
                : Text(
                    label,
                    style: AppTypography.buttonLabel.copyWith(
                      color: foregroundColor,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Shared rounded 12px text input matching Figma `Text Field` (5:10682, 5:10724).
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.hasError = false,
    this.suffixIcon,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hintText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool hasError;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final borderColor = hasError
        ? AppColors.errorBorder
        : AppColors.separatorVibrant;

    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: hasError ? AppColors.errorSurface : AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: borderColor, width: 1),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        obscureText: obscureText,
        autofocus: autofocus,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        style: AppTypography.bodyRegular.copyWith(
          fontSize: 17,
          letterSpacing: -0.43,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          hintText: hintText,
          hintStyle: AppTypography.bodyRegular.copyWith(
            fontSize: 17,
            letterSpacing: -0.43,
            color: AppColors.gray2,
          ),
          suffixIcon: suffixIcon,
          suffixIconConstraints: const BoxConstraints(
            minWidth: 32,
            minHeight: 32,
          ),
        ),
      ),
    );
  }
}

/// Inline accessible error caption with Figma `alert_triangle.svg` (5:11156).
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner({super.key, required this.message, this.centered = false});

  final String message;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: centered
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: SvgPicture.asset(
            AppAssets.iconAlertTriangle,
            width: 12,
            height: 12,
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            message,
            textAlign: centered ? TextAlign.center : TextAlign.start,
            style: AppTypography.errorCaption,
          ),
        ),
      ],
    );
  }
}

/// Back button using Figma `arrow_left_sm.svg` with >= 44x44 accessible tap target.
class AuthBackButton extends StatelessWidget {
  const AuthBackButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        width: 44,
        height: 44,
        child: Center(
          child: SvgPicture.asset(
            AppAssets.iconArrowLeftSm,
            width: 24,
            height: 24,
          ),
        ),
      ),
    );
  }
}
