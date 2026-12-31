import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_error.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/address_model.dart';
import '../providers/addresses_controller.dart';

/// Saved Addresses list screen matching Figma `238:3965` and Delete confirmation
/// dialog matching Figma `238:4159`.
class AddressesListScreen extends ConsumerWidget {
  const AddressesListScreen({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AddressModel address,
  ) async {
    final labelPrefix =
        (address.label != null && address.label!.trim().isNotEmpty)
        ? '${address.label!.trim()} \u2014 '
        : '';

    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surfaceWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Delete this address?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.labelPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'This will permanently remove $labelPrefix${address.line1} from your saved addresses.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  color: AppColors.textSecondaryAccessible,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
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
                          'Cancel',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.labelPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: const Color(0xFFFF3B30),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        child: const Text(
                          'Delete',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;
    try {
      await ref
          .read(addressesControllerProvider.notifier)
          .deleteAddress(address.id);
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.textDangerAccessible,
        ),
      );
    }
  }

  Future<void> _setDefault(
    BuildContext context,
    WidgetRef ref,
    AddressModel address,
  ) async {
    try {
      await ref
          .read(addressesControllerProvider.notifier)
          .setDefault(address.id);
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.textDangerAccessible,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(addressesControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundPrimary,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header (`238:3965`)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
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
                    'Saved addresses',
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

            Expanded(
              child: addressesAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.actionPrimary,
                  ),
                ),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Could not load addresses',
                        style: AppTypography.compactTitle.copyWith(
                          color: AppColors.textDangerAccessible,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        err.toString(),
                        textAlign: TextAlign.center,
                        style: AppTypography.errorCaption,
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () => ref
                            .read(addressesControllerProvider.notifier)
                            .refresh(),
                        child: const Text(
                          'Retry',
                          style: TextStyle(color: AppColors.actionPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
                data: (addresses) => ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    if (addresses.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            'No saved addresses yet.',
                            style: AppTypography.bodySecondary,
                          ),
                        ),
                      ),
                    for (int i = 0; i < addresses.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      _AddressCard(
                        address: addresses[i],
                        onEdit: () => context.push(
                          '/addresses/edit',
                          extra: addresses[i],
                        ),
                        onDelete: () =>
                            _confirmDelete(context, ref, addresses[i]),
                        onSetDefault: () =>
                            _setDefault(context, ref, addresses[i]),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => context.push('/addresses/add'),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.surfaceWhite,
                          side: const BorderSide(
                            color: AppColors.actionPrimary,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                          ),
                        ),
                        child: const Text(
                          '+ Add new address',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.actionPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.onEdit,
    required this.onDelete,
    required this.onSetDefault,
  });

  final AddressModel address;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSetDefault;

  @override
  Widget build(BuildContext context) {
    final badgeLabel =
        (address.label != null && address.label!.trim().isNotEmpty)
        ? address.label!.trim()
        : 'Address';
    final subLine = [
      if (address.line2 != null && address.line2!.trim().isNotEmpty)
        address.line2!.trim(),
      '${address.city}, ${address.state} ${address.zip}',
    ].join(', ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.actionPrimary,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Text(
                  badgeLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              if (address.isDefault) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCE8E0),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: const Text(
                    'Default',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.labelPrimary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            address.line1,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.labelPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subLine,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.labelSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _ActionLink(
                label: 'Edit',
                color: AppColors.actionPrimary,
                onTap: onEdit,
              ),
              const SizedBox(width: 16),
              _ActionLink(
                label: 'Delete',
                color: AppColors.textDangerAccessible,
                onTap: onDelete,
              ),
              if (!address.isDefault) ...[
                const SizedBox(width: 16),
                _ActionLink(
                  label: 'Set as default',
                  color: AppColors.labelPrimary,
                  onTap: onSetDefault,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionLink extends StatelessWidget {
  const _ActionLink({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }
}
