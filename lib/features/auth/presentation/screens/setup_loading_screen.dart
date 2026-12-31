import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../widgets/auth_widgets.dart';

/// Loading / setup transition screen matching Figma `5:11214`.
class SetupLoadingScreen extends StatefulWidget {
  const SetupLoadingScreen({
    super.key,
    this.title = 'Setting up your account',
    this.nextRoute = '/home',
  });

  final String title;
  final String nextRoute;

  @override
  State<SetupLoadingScreen> createState() => _SetupLoadingScreenState();
}

class _SetupLoadingScreenState extends State<SetupLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _navTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) context.go(widget.nextRoute);
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SizedBox(
                  height: 44,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(widget.title, style: AppTypography.compactTitle),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: AuthBackButton(
                          onTap: () => context.go(widget.nextRoute),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) {
                          return Transform.translate(
                            offset: Offset(
                              0,
                              math.sin(_controller.value * math.pi) * 24,
                            ),
                            child: child,
                          );
                        },
                        child: Transform.rotate(
                          angle: 24.99 * math.pi / 180,
                          child: Opacity(
                            opacity: 0.9,
                            child: Image.asset(
                              AppAssets.splashAccent1,
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 112),
                      Image.asset(
                        AppAssets.loadingIllustration,
                        width: 144,
                        height: 77,
                        fit: BoxFit.cover,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Setting up your store\u2026\nThis may take a moment.',
                        textAlign: TextAlign.center,
                        style: AppTypography.loadingCaption,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
