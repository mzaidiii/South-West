import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/phase8_models.dart';
import '../../data/phase8_repository.dart';

final ordersSearchQueryProvider =
    NotifierProvider<OrdersSearchNotifier, String>(OrdersSearchNotifier.new);

class OrdersSearchNotifier extends Notifier<String> {
  @override
  String build() => '';
  void setQuery(String value) => state = value;
}

final ordersListProvider = FutureProvider.autoDispose<List<OrderModel>>((
  ref,
) async {
  final isAuth = ref.watch(authControllerProvider).isAuthenticated;
  if (!isAuth) return const [];
  final q = ref.watch(ordersSearchQueryProvider);
  return ref.watch(phase8RepositoryProvider).listOrders(query: q);
});

final activeOrdersProvider = FutureProvider.autoDispose<List<OrderModel>>((
  ref,
) async {
  final isAuth = ref.watch(authControllerProvider).isAuthenticated;
  if (!isAuth) return const [];
  return ref.watch(phase8RepositoryProvider).getActiveOrders();
});

final orderDetailProvider = FutureProvider.autoDispose.family<OrderModel, int>((
  ref,
  orderId,
) async {
  return ref.watch(phase8RepositoryProvider).getOrderDetail(orderId);
});

final orderRefundProvider =
    FutureProvider.autoDispose.family<OrderRefundModel, int>((
      ref,
      orderId,
    ) async {
      return ref.watch(phase8RepositoryProvider).getRefundStatus(orderId);
    });

final orderPaymentProvider =
    FutureProvider.autoDispose.family<OrderPaymentModel, int>((
      ref,
      orderId,
    ) async {
      return ref.watch(phase8RepositoryProvider).getOrderPaymentStatus(orderId);
    });
