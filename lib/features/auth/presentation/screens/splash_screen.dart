import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/auth_controller.dart';

/// Splash / Onboarding screen matching Figma `5:10583`.
///
/// Per user decision on G2, the two decorative veggies that used Figma WebGPU
/// shaders (`5:10591`, `5:10592`) are rendered with native Flutter blur,
/// rotation, and opacity matching the Figma screenshot.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _init();
    });
  }

  Future<void> _init() async {
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 1400));
    await Future.wait([
      minDelay,
      ref.read(authControllerProvider.notifier).bootstrap(),
    ]);

    if (!mounted) return;
    final authState = ref.read(authControllerProvider);
    if (authState.needsForceUpdate) return; // Stays on force-update view

    if (authState.isAuthenticated || authState.isGuest) {
      context.go('/home');
    } else {
      context.go('/welcome');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    if (authState.needsForceUpdate) {
      return Scaffold(
        backgroundColor: AppColors.brandYellowBg,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(AppAssets.logoSouthwest, width: 160),
                  const SizedBox(height: 24),
                  const Text(
                    'Update Required',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandOliveHeading,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    authState.forceUpdateError?.message ??
                        'Please update Southwest Farmers Market to continue.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.brandOliveHeading,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.brandYellowBg,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final sx = constraints.maxWidth / 402.0;
          final sy = constraints.maxHeight / 874.0;
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              // Large tilted grocery aisle display (bottom-right, rotated -21.73 deg)
              Positioned(
                left: 154 * sx - 575 * sx,
                bottom: -548 * sy,
                child: Transform.rotate(
                  angle: -21.73 * math.pi / 180,
                  child: Opacity(
                    opacity: 0.9,
                    child: Image.asset(
                      AppAssets.splashMain,
                      width: 1149 * sx,
                      height: 862 * sx,
                      fit: BoxFit.cover,
                      cacheWidth: 1000,
                    ),
                  ),
                ),
              ),
              // Green bell pepper (left edge)
              Positioned(
                left: -57 * sx,
                top: 251 * sy,
                child: Transform.rotate(
                  angle: 24.99 * math.pi / 180,
                  child: Opacity(
                    opacity: 0.9,
                    child: Image.asset(
                      AppAssets.splashAccent1,
                      width: 103 * sx,
                      height: 103 * sx,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              // Blurred yellow bell pepper (bottom-left)
              Positioned(
                left: -119 * sx,
                bottom: 135 * sy,
                child: Transform.flip(
                  flipY: true,
                  child: Transform.rotate(
                    angle: -108.67 * math.pi / 180,
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                      child: Image.asset(
                        AppAssets.splashAccentBlur,
                        width: 209 * sx,
                        height: 261 * sx,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
              // Blurred yellow bell pepper (right upper)
              Positioned(
                right: -74 * sx,
                bottom: 472 * sy,
                child: Transform.rotate(
                  angle: -71.33 * math.pi / 180,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                    child: Image.asset(
                      AppAssets.splashAccentBlur,
                      width: 104 * sx,
                      height: 130 * sx,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              // Right red chili (native blur/opacity replacing Figma WebGPU shader)
              Positioned(
                right: -3 * sx,
                bottom: 355 * sy,
                child: Transform.rotate(
                  angle: -45 * math.pi / 180,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 0.85, sigmaY: 0.85),
                    child: Opacity(
                      opacity: 0.8,
                      child: Image.asset(
                        AppAssets.splashAccentRight,
                        width: 99 * sx,
                        height: 124 * sx,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
              // Left red chili (native blur/opacity replacing Figma WebGPU shader)
              Positioned(
                left: 57 * sx,
                top: 225 * sy,
                child: Transform.rotate(
                  angle: 45 * math.pi / 180,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 1.15, sigmaY: 1.15),
                    child: Opacity(
                      opacity: 0.7,
                      child: Image.asset(
                        AppAssets.splashAccentLeft,
                        width: 86 * sx,
                        height: 86 * sx,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
              // Centered Southwest Farmers Market logo
              Center(
                child: Image.asset(
                  AppAssets.logoSouthwest,
                  width: 192 * sx,
                  height: 128 * sx,
                  fit: BoxFit.contain,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
