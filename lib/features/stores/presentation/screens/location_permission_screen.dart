import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/network/api_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../auth/presentation/widgets/auth_widgets.dart';
import '../../../phase7/presentation/providers/cart_controller.dart';
import '../../data/stores_repository.dart';
import '../providers/stores_providers.dart';

/// Location Permission Pre-Screen strictly matching Figma `238:4274`.
///
/// Uses `permission_handler` + `geolocator` (compatible with Android & iOS) to
/// request permission, read current coordinates, and call `POST /location/resolve`.
class LocationPermissionScreen extends ConsumerStatefulWidget {
  const LocationPermissionScreen({super.key});

  @override
  ConsumerState<LocationPermissionScreen> createState() =>
      _LocationPermissionScreenState();
}

class _LocationPermissionScreenState
    extends ConsumerState<LocationPermissionScreen> {
  bool _isLoading = false;
  String? _errorMessage;
  bool _showOpenSettings = false;
  bool _showLocationSettings = false;

  Future<void> _onUseCurrentLocation() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _showOpenSettings = false;
      _showLocationSettings = false;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage =
              'Location services are turned off. Please enable GPS to find your nearest store.';
          _showLocationSettings = true;
        });
        return;
      }

      var status = await Permission.locationWhenInUse.status;
      if (!status.isGranted) {
        status = await Permission.locationWhenInUse.request();
      }

      if (status.isPermanentlyDenied || status.isRestricted) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage =
              'Location access is disabled. Allow location access in Settings or enter your address manually.';
          _showOpenSettings = true;
        });
        return;
      }

      if (!status.isGranted) {
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage =
              'Location permission was denied. You can try again or enter your address manually.';
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );

      final resolved = await ref
          .read(storesRepositoryProvider)
          .resolveLocation(
            latitude: position.latitude,
            longitude: position.longitude,
          );

      if (!mounted) return;
      setState(() => _isLoading = false);

      final store = resolved.store;
      if (store != null && resolved.deliveryAvailable) {
        final cart = ref.read(cartControllerProvider).asData?.value;
        if (cart != null &&
            !cart.isEmpty &&
            cart.storeId != null &&
            cart.storeId != store.id) {
          final switched = await context.push<bool>(
            '/cart/switch-store',
            extra: {'storeId': store.id, 'storeName': store.name},
          );
          if (switched == true && mounted) {
            ref.read(selectedStoreProvider.notifier).select(store);
            context.push('/stores/${store.id}/selected', extra: store);
          }
          return;
        }
        ref.read(selectedStoreProvider.notifier).select(store);
        context.push('/stores/${store.id}/selected', extra: store);
      } else {
        final label = store != null
            ? '${store.name}${resolved.distanceMi != null ? ' (${resolved.distanceMi!.toStringAsFixed(1)} mi away)' : ''}'
            : null;
        context.push('/outside-service-area', extra: label);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Could not determine your current location. Please try again or enter your address manually.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 16),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/home');
                        }
                      },
                      icon: const Icon(
                        Icons.chevron_left,
                        size: 28,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    const Text(
                      'Enable location',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 56),
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD4EFE0),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.location_on_outlined,
                    size: 30,
                    color: AppColors.actionPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Center(
                child: Text(
                  'Find your nearest store',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.labelPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Enable location to find the nearest Southwest store and confirm delivery availability.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySecondary,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEC),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textDangerAccessible,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 28),
              AuthPrimaryButton(
                label: 'Use current location',
                isLoading: _isLoading,
                onPressed: _isLoading ? null : _onUseCurrentLocation,
              ),
              if (_showOpenSettings) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => openAppSettings(),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surfaceWhite,
                      side: const BorderSide(
                        color: AppColors.buttonOutlineBorder,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    child: const Text(
                      'Open settings',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.43,
                        color: AppColors.actionPrimary,
                      ),
                    ),
                  ),
                ),
              ],
              if (_showLocationSettings) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => Geolocator.openLocationSettings(),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surfaceWhite,
                      side: const BorderSide(
                        color: AppColors.buttonOutlineBorder,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    child: const Text(
                      'Turn on location services',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.43,
                        color: AppColors.actionPrimary,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: _isLoading
                      ? null
                      : () => context.push('/addresses/add'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surfaceWhite,
                    side: const BorderSide(
                      color: AppColors.buttonOutlineBorder,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                  ),
                  child: const Text(
                    'Enter address manually',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.43,
                      color: AppColors.labelPrimary,
                    ),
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
