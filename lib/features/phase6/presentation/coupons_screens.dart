import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/presentation/providers/auth_controller.dart';
import '../data/models/phase6_models.dart';
import '../data/phase6_repository.dart';
import 'providers/phase6_providers.dart';

/// Shared yellow-to-white gradient shell used across CouponsFlow (`420:8460`).
class _CouponScaffold extends StatelessWidget {
  const _CouponScaffold({required this.title, required this.body});

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceWhite,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.2, 0.3],
            colors: [
              AppColors.tileAccentYellow,
              AppColors.brandYellowBg,
              AppColors.surfaceWhite,
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(
                        Icons.chevron_left,
                        size: 28,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// Coupons + Clipped Coupons screen matching Figma `420:8460`.
/// Live Railway currently returns `total: 0` on `GET /coupons`.
class CouponsScreen extends ConsumerStatefulWidget {
  const CouponsScreen({super.key});

  @override
  ConsumerState<CouponsScreen> createState() => _CouponsScreenState();
}

class _CouponsScreenState extends ConsumerState<CouponsScreen> {
  String _tab = 'all'; // all | clipped | expiring
  int? _busyCouponId;

  Future<void> _toggleClip(CouponModel coupon, bool clip) async {
    final isAuth = ref.read(authControllerProvider).isAuthenticated;
    if (!isAuth) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to clip coupons.')),
      );
      return;
    }

    setState(() => _busyCouponId = coupon.id);
    try {
      final repo = ref.read(phase6RepositoryProvider);
      if (clip) {
        await repo.clipCoupon(coupon.id);
      } else {
        await repo.unclipCoupon(coupon.id);
      }
      ref.invalidate(couponsListProvider);
      ref.invalidate(clippedCouponsProvider);
      if (!mounted) return;
      if (!clip) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Coupon unclipped'),
            action: SnackBarAction(
              label: 'Undo',
              textColor: AppColors.tileAccentYellow,
              onPressed: () => _toggleClip(coupon, true),
            ),
          ),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.textDangerAccessible,
        ),
      );
    } finally {
      if (mounted) setState(() => _busyCouponId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final couponsAsync = ref.watch(couponsListProvider);
    final clippedAsync = ref.watch(clippedCouponsProvider);

    return _CouponScaffold(
      title: _tab == 'clipped' ? 'Clipped Coupons' : 'Coupons',
      body: Column(
        children: [
          // Filter pills: All | Clipped | Expiring
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                _TabPill(
                  label: 'All',
                  selected: _tab == 'all',
                  onTap: () => setState(() => _tab = 'all'),
                ),
                const SizedBox(width: 8),
                _TabPill(
                  label: 'Clipped',
                  selected: _tab == 'clipped',
                  onTap: () => setState(() => _tab = 'clipped'),
                ),
                const SizedBox(width: 8),
                _TabPill(
                  label: 'Expiring',
                  selected: _tab == 'expiring',
                  onTap: () => setState(() => _tab = 'expiring'),
                ),
              ],
            ),
          ),

          Expanded(
            child: (_tab == 'clipped' ? clippedAsync : couponsAsync).when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: AppColors.actionPrimary,
                ),
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Could not load coupons',
                      style: AppTypography.compactTitle.copyWith(
                        color: AppColors.textDangerAccessible,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      err.toString(),
                      textAlign: TextAlign.center,
                      style: AppTypography.errorCaption,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        ref.invalidate(couponsListProvider);
                        ref.invalidate(clippedCouponsProvider);
                      },
                      child: const Text(
                        'Retry',
                        style: TextStyle(color: AppColors.actionPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              data: (raw) {
                final clippedIds = {
                  for (final c in clippedAsync.asData?.value ?? const <CouponModel>[])
                    c.id,
                };
                final merged = raw
                    .map(
                      (c) => clippedIds.contains(c.id)
                          ? c.copyWith(isClipped: true)
                          : c,
                    )
                    .toList();
                final list = _tab == 'expiring'
                    ? merged.where((c) => c.isExpiringSoon).toList()
                    : merged;

                final featured = list.where((c) => !c.isExpiringSoon).toList();
                final expiring = list.where((c) => c.isExpiringSoon).toList();

                return RefreshIndicator(
                  color: AppColors.actionPrimary,
                  onRefresh: () async {
                    ref.invalidate(couponsListProvider);
                    ref.invalidate(clippedCouponsProvider);
                    await ref.read(couponsListProvider.future);
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                    children: [
                      if (_tab == 'all')
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEBF3FE),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 16,
                                color: Color(0xFF1D4ED8),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Clip a coupon once \u2014 savings apply automatically at checkout.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1D4ED8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      if (list.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.local_offer_outlined,
                                size: 46,
                                color: AppColors.gray2,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _tab == 'clipped'
                                    ? 'No clipped coupons yet'
                                    : (_tab == 'expiring'
                                          ? 'No coupons expiring soon'
                                          : 'No coupons available right now'),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.labelPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Check back later for new store savings.',
                                textAlign: TextAlign.center,
                                style: AppTypography.bodySecondary,
                              ),
                            ],
                          ),
                        )
                      else if (_tab == 'all') ...[
                        if (featured.isNotEmpty) ...[
                          const Text(
                            'Featured for you',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final c in featured) ...[
                            _CouponRowCard(
                              coupon: c,
                              isBusy: _busyCouponId == c.id,
                              onTap: () => context.push(
                                '/coupons/${c.id}',
                                extra: c,
                              ),
                              onClipToggle: () => _toggleClip(c, !c.isClipped),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ],
                        if (expiring.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Expiring soon',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final c in expiring) ...[
                            _CouponRowCard(
                              coupon: c,
                              isBusy: _busyCouponId == c.id,
                              onTap: () => context.push(
                                '/coupons/${c.id}',
                                extra: c,
                              ),
                              onClipToggle: () => _toggleClip(c, !c.isClipped),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ],
                      ] else ...[
                        for (final c in list) ...[
                          _CouponRowCard(
                            coupon: c,
                            isBusy: _busyCouponId == c.id,
                            showUnclipLabel: _tab == 'clipped',
                            onTap: () => context.push(
                              '/coupons/${c.id}',
                              extra: c,
                            ),
                            onClipToggle: () => _toggleClip(c, !c.isClipped),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Coupon Details screen matching Figma `420:8460` (`Coupon Details`).
class CouponDetailScreen extends ConsumerStatefulWidget {
  const CouponDetailScreen({
    super.key,
    required this.couponId,
    this.initial,
  });

  final int couponId;
  final CouponModel? initial;

  @override
  ConsumerState<CouponDetailScreen> createState() => _CouponDetailScreenState();
}

class _CouponDetailScreenState extends ConsumerState<CouponDetailScreen> {
  bool _busy = false;

  Future<void> _toggleClip(CouponModel c) async {
    final isAuth = ref.read(authControllerProvider).isAuthenticated;
    if (!isAuth) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to clip coupons.')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final repo = ref.read(phase6RepositoryProvider);
      if (c.isClipped) {
        await repo.unclipCoupon(c.id);
      } else {
        await repo.clipCoupon(c.id);
      }
      ref.invalidate(couponDetailProvider(widget.couponId));
      ref.invalidate(couponsListProvider);
      ref.invalidate(clippedCouponsProvider);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: AppColors.textDangerAccessible,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncDetail = ref.watch(couponDetailProvider(widget.couponId));
    final coupon = asyncDetail.asData?.value ?? widget.initial;

    return _CouponScaffold(
      title: 'Coupon Details',
      body: coupon == null
          ? asyncDetail.when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                  color: AppColors.actionPrimary,
                ),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Could not load coupon: $err',
                    style: AppTypography.errorCaption,
                  ),
                ),
              ),
              data: (_) => const SizedBox.shrink(),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                // Green coupon banner card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.actionPrimary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'COUPON',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        coupon.title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      if (coupon.description != null &&
                          coupon.description!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          coupon.description!.trim(),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Terms card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    children: [
                      if (coupon.eligibleSummary != null &&
                          coupon.eligibleSummary!.trim().isNotEmpty) ...[
                        _DetailRow(
                          label: 'Eligible items',
                          value: coupon.eligibleSummary!.trim(),
                        ),
                        const Divider(height: 20),
                      ],
                      if (coupon.minSpend != null) ...[
                        _DetailRow(
                          label: 'Minimum spend',
                          value: '\$${coupon.minSpend!.toStringAsFixed(2)}',
                        ),
                        const Divider(height: 20),
                      ],
                      if (coupon.formattedExpiry.isNotEmpty) ...[
                        _DetailRow(
                          label: 'Expires',
                          value: coupon.formattedExpiry,
                        ),
                        if (coupon.limitText != null) const Divider(height: 20),
                      ],
                      if (coupon.limitText != null)
                        _DetailRow(label: 'Limit', value: coupon.limitText!),
                      if (coupon.code != null && coupon.code!.isNotEmpty) ...[
                        const Divider(height: 20),
                        _DetailRow(label: 'Code', value: coupon.code!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Savings are applied automatically at checkout when the minimum spend is met. Cannot be combined with other order-level coupons.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.labelVibrantSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _busy || coupon.isExpired
                        ? null
                        : () => _toggleClip(coupon),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: AppColors.actionPrimary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    child: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            coupon.isExpired
                                ? 'Expired'
                                : (coupon.isClipped
                                      ? 'Unclip Coupon'
                                      : 'Clip Coupon'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton(
                    onPressed: () => context.push('/search'),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.actionPrimary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                    child: const Text(
                      'View eligible items',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.actionPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Minimum Spend Not Met screen matching Figma `420:8460`.
class CouponMinSpendScreen extends StatelessWidget {
  const CouponMinSpendScreen({
    super.key,
    required this.coupon,
    required this.currentSubtotal,
  });

  final CouponModel coupon;
  final double currentSubtotal;

  @override
  Widget build(BuildContext context) {
    final target = coupon.minSpend ?? 0;
    final remaining = (target - currentSubtotal).clamp(0, double.infinity);
    final progress = target > 0
        ? (currentSubtotal / target).clamp(0.0, 1.0)
        : 1.0;

    return _CouponScaffold(
      title: 'Minimum Spend Not Met',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8DB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF2DF8A)),
            ),
            child: Text(
              coupon.hint?.isNotEmpty == true
                  ? coupon.hint!
                  : 'Add \$${remaining.toStringAsFixed(2)} more to use ${coupon.title}.',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.brandOliveHeading,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '\$${currentSubtotal.toStringAsFixed(2)} of \$${target.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.labelPrimary,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.gray5,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.actionPrimary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _CouponRowCard(
            coupon: coupon,
            isBusy: false,
            onTap: () {},
            onClipToggle: () => context.pop(),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => context.push('/search'),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: AppColors.actionPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
              child: const Text(
                'Shop eligible items',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Coupon Conflict picker screen matching Figma `420:8460`.
class CouponConflictScreen extends StatefulWidget {
  const CouponConflictScreen({super.key, required this.coupons});

  final List<CouponModel> coupons;

  @override
  State<CouponConflictScreen> createState() => _CouponConflictScreenState();
}

class _CouponConflictScreenState extends State<CouponConflictScreen> {
  late int _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.coupons.isNotEmpty ? widget.coupons.first.id : 0;
  }

  @override
  Widget build(BuildContext context) {
    return _CouponScaffold(
      title: 'Coupon Conflict',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8DB),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF2DF8A)),
            ),
            child: const Text(
              'Only one order-level coupon can be used per order. We picked the best savings for you.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.brandOliveHeading,
              ),
            ),
          ),
          const SizedBox(height: 14),
          for (final c in widget.coupons)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _selectedId == c.id
                      ? AppColors.actionPrimary
                      : AppColors.cardBorder,
                  width: _selectedId == c.id ? 1.5 : 1,
                ),
              ),
              child: ListTile(
                onTap: () => setState(() => _selectedId = c.id),
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE6F4EA),
                  child: Icon(
                    Icons.percent,
                    size: 18,
                    color: AppColors.actionPrimary,
                  ),
                ),
                title: Text(
                  c.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: c.estimatedSavings != null
                    ? Text(
                        'Saves \$${c.estimatedSavings!.toStringAsFixed(2)}',
                      )
                    : null,
                trailing: Icon(
                  _selectedId == c.id
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: _selectedId == c.id
                      ? AppColors.actionPrimary
                      : AppColors.gray2,
                ),
              ),
            ),
          const SizedBox(height: 6),
          const Text(
            "The coupon you don't use stays clipped for your next order.",
            style: TextStyle(
              fontSize: 12,
              color: AppColors.labelVibrantSecondary,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                final chosen = widget.coupons
                    .where((c) => c.id == _selectedId)
                    .firstOrNull;
                context.pop(chosen);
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
                'Apply coupon',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: TextButton(
              onPressed: () => context.pop(),
              child: const Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.labelPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CouponRowCard extends StatelessWidget {
  const _CouponRowCard({
    required this.coupon,
    required this.isBusy,
    required this.onTap,
    required this.onClipToggle,
    this.showUnclipLabel = false,
  });

  final CouponModel coupon;
  final bool isBusy;
  final VoidCallback onTap;
  final VoidCallback onClipToggle;
  final bool showUnclipLabel;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: coupon.isExpired
                    ? const Color(0xFFF2F2F7)
                    : (coupon.isExpiringSoon
                          ? const Color(0xFFFFF8DB)
                          : const Color(0xFFE6F4EA)),
                shape: BoxShape.circle,
              ),
              child: Icon(
                coupon.isExpiringSoon ? Icons.schedule : Icons.percent,
                size: 18,
                color: coupon.isExpired
                    ? AppColors.gray2
                    : (coupon.isExpiringSoon
                          ? const Color(0xFFB45309)
                          : AppColors.actionPrimary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    coupon.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.labelPrimary,
                    ),
                  ),
                  if (coupon.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      coupon.subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.labelVibrantSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (coupon.isExpired)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDECEC),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: const Text(
                  'Expired',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFC62828),
                  ),
                ),
              )
            else if (coupon.isApplied)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F4EA),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: const Text(
                  'Applied',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.actionPrimary,
                  ),
                ),
              )
            else if (showUnclipLabel && coupon.isClipped)
              OutlinedButton(
                onPressed: isBusy ? null : onClipToggle,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                  side: const BorderSide(color: AppColors.cardBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: const Text(
                  'Unclip',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.labelPrimary,
                  ),
                ),
              )
            else if (coupon.isClipped)
              GestureDetector(
                onTap: isBusy ? null : onClipToggle,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F4EA),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: const Text(
                    '\u2713 Clipped',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.actionPrimary,
                    ),
                  ),
                ),
              )
            else
              ElevatedButton(
                onPressed: isBusy ? null : onClipToggle,
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.actionPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
                child: const Text(
                  'Clip',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.actionPrimary : AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: selected ? AppColors.actionPrimary : AppColors.cardBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.labelPrimary,
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.labelVibrantSecondary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.labelPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
