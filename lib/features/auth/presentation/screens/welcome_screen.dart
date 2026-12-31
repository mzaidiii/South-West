import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../widgets/auth_legal_footer.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/food_mosaic_grid.dart';

/// Welcome / Login-Signup screen matching Figma `5:10594`.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.brandYellowBg,
      body: Stack(
        children: [
          // Brand yellow top hero + staggered grocery mosaic
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Image.asset(
                  AppAssets.logoSouthwest,
                  width: 118,
                  height: 79,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 4),
                const SizedBox(
                  width: 286,
                  child: Text(
                    'Get your groceries\ndelivered to your doorstep\nwithin 30 min',
                    textAlign: TextAlign.center,
                    style: AppTypography.welcomeHero,
                  ),
                ),
                const SizedBox(height: 16),
                const Expanded(child: FoodMosaicGrid()),
              ],
            ),
          ),

          // Bottom white rounded-top action sheet (`5:10661`)
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadii.sheetTop),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sheetHorizontal,
                    AppSpacing.sheetVertical,
                    AppSpacing.sheetHorizontal,
                    16,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Get started with SOUTHWEST',
                        textAlign: TextAlign.center,
                        style: AppTypography.sheetHeading,
                      ),
                      const SizedBox(height: 28),
                      AuthPrimaryButton(
                        label: 'Sign up',
                        onPressed: () =>
                            context.push('/auth/entry?mode=signup'),
                      ),
                      const SizedBox(height: AppSpacing.buttonGap),
                      AuthPrimaryButton(
                        label: 'Log in',
                        isSecondary: true,
                        onPressed: () =>
                            context.push('/auth/entry?mode=login'),
                      ),
                      const SizedBox(height: 24),
                      const AuthLegalFooter(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
