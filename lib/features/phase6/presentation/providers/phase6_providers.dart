import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../catalog/presentation/providers/catalog_providers.dart';
import '../../data/models/phase6_models.dart';
import '../../data/phase6_repository.dart';

/// Loads `GET /weekly-specials?store_id=<id>`.
final weeklySpecialsProvider = FutureProvider<List<WeeklySpecialModel>>((
  ref,
) async {
  final storeId = await ref.watch(effectiveStoreIdProvider.future);
  return ref
      .watch(phase6RepositoryProvider)
      .getWeeklySpecials(storeId: storeId);
});

/// Loads published store coupons (`GET /coupons?store_id=<id>`).
final couponsListProvider = FutureProvider<List<CouponModel>>((ref) async {
  final storeId = await ref.watch(effectiveStoreIdProvider.future);
  if (storeId == null) return const [];
  return ref.watch(phase6RepositoryProvider).getCoupons(storeId: storeId);
});

/// Loads customer clipped coupons (`GET /coupons/clipped`) when signed in.
final clippedCouponsProvider = FutureProvider<List<CouponModel>>((ref) async {
  final isAuth = ref.watch(authControllerProvider).isAuthenticated;
  if (!isAuth) return const [];
  return ref.watch(phase6RepositoryProvider).getClippedCoupons();
});

/// Loads coupon detail (`GET /coupons/{id}?store_id=<id>`).
final couponDetailProvider = FutureProvider.family<CouponModel, int>((
  ref,
  couponId,
) async {
  final storeId = await ref.watch(effectiveStoreIdProvider.future);
  if (storeId == null) {
    throw Exception('Select a store first to view coupon details.');
  }
  return ref
      .watch(phase6RepositoryProvider)
      .getCouponDetail(id: couponId, storeId: storeId);
});
