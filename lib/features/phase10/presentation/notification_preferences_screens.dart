import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../phase8/presentation/order_detail_screens.dart';
import '../data/models/phase10_models.dart';
import '../data/phase10_repository.dart';
import 'providers/phase10_providers.dart';

/// Push Permission pre-prompt matching Figma `396:29987` (`Stay in the loop`).
class PushPermissionScreen extends StatelessWidget {
  const PushPermissionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Phase8Scaffold(
      title: 'Notifications',
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.successBannerBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_active_outlined,
                  size: 30,
                  color: AppColors.actionPrimary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Stay in the loop',
              textAlign: TextAlign.center,
              style: AppTypography.sheetHeading,
            ),
            const SizedBox(height: 6),
            const Text(
              'Get timely order updates, stock alerts, and requests to review a substitute.',
              textAlign: TextAlign.center,
              style: AppTypography.bodySecondary,
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose what you receive',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'You can change your preferences anytime. Your device will ask for permission next.',
                    style: AppTypography.bodySecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Prefer not to allow push?',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Find order requests in your in-app inbox. Notification preferences are available too.',
                    style: AppTypography.bodySecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () async {
                  await Permission.notification.request();
                  if (!context.mounted) return;
                  context.pushReplacement('/notifications/preferences');
                },
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.actionPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: const Text(
                  'Continue to permission request',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: () => context.pushReplacement('/notifications'),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.cardBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: const Text(
                  'Not now - use in-app alerts',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.labelPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Notification Preferences screen matching Figma `396:29987`.
/// Wires all 4 API-backed toggles (`GET`/`PUT /me/notification-preferences`:
/// `order_updates`, `promotions`, `stock_alerts`, `support`) + real OS
/// permission check (`Permission.notification` + `openAppSettings`).
class NotificationPreferencesScreen extends ConsumerStatefulWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  ConsumerState<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends ConsumerState<NotificationPreferencesScreen> {
  bool _osAllowed = true;
  bool _saving = false;
  NotificationPreferencesModel? _local;

  @override
  void initState() {
    super.initState();
    _checkOsPermission();
  }

  Future<void> _checkOsPermission() async {
    final status = await Permission.notification.status;
    if (!mounted) return;
    setState(() => _osAllowed = status.isGranted);
  }

  Future<void> _update(NotificationPreferencesModel next) async {
    final prev = _local;
    setState(() {
      _local = next;
      _saving = true;
    });
    try {
      final saved = await ref
          .read(phase10RepositoryProvider)
          .updatePreferences(next);
      ref.invalidate(notificationPrefsProvider);
      if (!mounted) return;
      setState(() {
        _local = saved;
        _saving = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _local = prev;
        _saving = false;
      });
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            persist: false,
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.textDangerAccessible,
            content: Text(e.message),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefsAsync = ref.watch(notificationPrefsProvider);
    final prefs =
        _local ??
        prefsAsync.asData?.value ??
        const NotificationPreferencesModel();

    return Phase8Scaffold(
      title: 'Notifications',
      body: prefsAsync.isLoading && _local == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.actionPrimary),
            )
          : SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _osAllowed
                          ? AppColors.successBannerBg
                          : const Color(0xFFFFF8DB),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _osAllowed
                              ? 'Push allowed on this device'
                              : 'Push is off on this device',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _osAllowed
                                ? AppColors.actionPrimary
                                : AppColors.brandOliveHeading,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _osAllowed
                              ? 'Device permission is on. Choose your preferences below.'
                              : 'Notifications are blocked in your device settings. App preferences cannot turn them on.',
                          style: const TextStyle(fontSize: 12),
                        ),
                        if (!_osAllowed) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            height: 40,
                            child: ElevatedButton(
                              onPressed: openAppSettings,
                              style: ElevatedButton.styleFrom(
                                elevation: 0,
                                backgroundColor: AppColors.actionPrimary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                ),
                              ),
                              child: const Text(
                                'Open settings',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Notification preferences',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.labelVibrantSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeTrackColor: AppColors.actionPrimary,
                          title: const Text(
                            'Order updates',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: const Text(
                            'Confirmations, substitutions, delays & pickup updates',
                            style: TextStyle(fontSize: 12),
                          ),
                          value: prefs.orderUpdates,
                          onChanged: _saving
                              ? null
                              : (v) => _update(
                                  prefs.copyWith(orderUpdates: v),
                                ),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeTrackColor: AppColors.actionPrimary,
                          title: const Text(
                            'Stock alerts',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: const Text(
                            'Restock notifications for saved products',
                            style: TextStyle(fontSize: 12),
                          ),
                          value: prefs.stockAlerts,
                          onChanged: _saving
                              ? null
                              : (v) =>
                                    _update(prefs.copyWith(stockAlerts: v)),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeTrackColor: AppColors.actionPrimary,
                          title: const Text(
                            'Promotions & deals',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: const Text(
                            'Weekly specials, coupons & store offers',
                            style: TextStyle(fontSize: 12),
                          ),
                          value: prefs.promotions,
                          onChanged: _saving
                              ? null
                              : (v) => _update(prefs.copyWith(promotions: v)),
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          activeTrackColor: AppColors.actionPrimary,
                          title: const Text(
                            'Support updates',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: const Text(
                            'Replies on your help & support tickets',
                            style: TextStyle(fontSize: 12),
                          ),
                          value: prefs.support,
                          onChanged: _saving
                              ? null
                              : (v) => _update(prefs.copyWith(support: v)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton(
                      onPressed: () => context.push('/notifications'),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.cardBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                      ),
                      child: const Text(
                        'View notification inbox',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
