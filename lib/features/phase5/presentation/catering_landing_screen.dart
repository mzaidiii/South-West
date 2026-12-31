import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../data/models/phase5_models.dart';
import 'providers/phase5_providers.dart';

/// Catering Landing screen matching Figma `261:4358` (`Catering - Landing`).
///
/// Per user decision & **G20**/**G21**:
/// - Unpriced items (`price <= 0`) are filtered out client-side.
/// - Missing API fields (category filter pills, star ratings, compare-at old
///   prices) are intentionally hidden until backend provides them.
class CateringLandingScreen extends ConsumerWidget {
  const CateringLandingScreen({super.key});

  String _noticeBannerText(List<CateringProductModel> items) {
    if (items.isEmpty) {
      return "Catering orders require advance notice.";
    }
    final days = items.map((e) => e.advanceNoticeDays).toSet().toList()..sort();
    if (days.length == 1) {
      final d = days.first;
      return "Catering orders require at least $d ${d == 1 ? 'day' : 'days'}' notice.";
    }
    return "Catering orders require ${days.first}\u2013${days.last} days' advance notice.";
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(cateringProductsProvider);

    return Scaffold(
      backgroundColor: AppColors.surfaceWhite,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.22, 0.34],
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 16, 4),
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
                    const Expanded(
                      child: Text(
                        'Catering',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.labelPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Home / Categories / Catering',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.labelSecondary,
                  ),
                ),
              ),

              Expanded(
                child: productsAsync.when(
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
                          'Could not load catering items',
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
                          onPressed: () =>
                              ref.invalidate(cateringProductsProvider),
                          child: const Text(
                            'Retry',
                            style: TextStyle(color: AppColors.actionPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  data: (items) => RefreshIndicator(
                    color: AppColors.actionPrimary,
                    onRefresh: () async {
                      ref.invalidate(cateringProductsProvider);
                      await ref.read(cateringProductsProvider.future);
                    },
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                      children: [
                        // Advance notice banner (`261:4358`)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF8DB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFF2DF8A),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.event_available_outlined,
                                size: 18,
                                color: AppColors.brandOliveHeading,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _noticeBannerText(items),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.brandOliveHeading,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        if (items.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(
                              child: Text(
                                'No priced catering items are available at this store right now.',
                                textAlign: TextAlign.center,
                                style: AppTypography.bodySecondary,
                              ),
                            ),
                          )
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: items.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  mainAxisExtent: 236,
                                ),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              return _CateringCard(
                                item: item,
                                onTap: () => context.push(
                                  '/catering/detail',
                                  extra: item,
                                ),
                              );
                            },
                          ),
                      ],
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

class _CateringCard extends StatelessWidget {
  const _CateringCard({required this.item, required this.onTap});

  final CateringProductModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final serves = item.servesLabel;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.32,
              child: item.image != null && item.image!.isNotEmpty
                  ? Image.network(
                      item.image!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _placeholder(),
                    )
                  : _placeholder(),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: AppColors.labelPrimary,
                      ),
                    ),
                    if (serves != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        serves,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.labelVibrantSecondary,
                        ),
                      ),
                    ],
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '\$${item.price.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.labelPrimary,
                            ),
                          ),
                        ),
                        Container(
                          width: 30,
                          height: 30,
                          decoration: const BoxDecoration(
                            color: AppColors.actionPrimary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                      ],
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

  Widget _placeholder() {
    return Container(
      color: AppColors.fillVibrantTertiary,
      child: const Center(
        child: Icon(
          Icons.celebration_outlined,
          size: 32,
          color: AppColors.gray2,
        ),
      ),
    );
  }
}
