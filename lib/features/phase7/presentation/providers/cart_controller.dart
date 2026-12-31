import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/phase7_models.dart';
import '../../data/phase7_repository.dart';

/// Holds live customer cart state across the entire app via Riverpod.
/// Guests see an empty cart (no guest cart endpoint exists — **G5**).
class CartController extends AsyncNotifier<CartModel> {
  String _selectedSubstitutionPref = 'allow_all';

  CartModel _applyServerCart(CartModel cart) {
    // GET /cart now authoritatively returns `substitution_preference`
    // (allow_all | ask_me | no_substitutions | null).
    _selectedSubstitutionPref = cart.hasSubstitutionPreference
        ? cart.substitutionPreference
        : 'allow_all';
    return cart;
  }

  CartModel _applyMutationCart(CartModel cart) {
    if (cart.hasSubstitutionPreference) {
      _selectedSubstitutionPref = cart.substitutionPreference;
      return cart;
    }
    return cart.copyWith(substitutionPreference: _selectedSubstitutionPref);
  }

  @override
  Future<CartModel> build() async {
    final authKey = ref.watch(
      authControllerProvider.select(
        (s) => (s.isAuthenticated, s.customer?.id),
      ),
    );
    if (!authKey.$1) {
      _selectedSubstitutionPref = 'allow_all';
      return const CartModel();
    }
    _selectedSubstitutionPref = 'allow_all';
    final cart = await ref.watch(phase7RepositoryProvider).getCart();
    return _applyServerCart(cart);
  }

  Future<void> refresh() async {
    final isAuth = ref.read(authControllerProvider).isAuthenticated;
    if (!isAuth) {
      _selectedSubstitutionPref = 'allow_all';
      state = const AsyncValue.data(CartModel());
      return;
    }
    state = await AsyncValue.guard(() async {
      final cart = await ref.read(phase7RepositoryProvider).getCart();
      return _applyServerCart(cart);
    });
  }

  Future<CartModel> addItem({
    required int storeId,
    int? productId,
    int? menuItemId,
    double quantity = 1,
    List<int>? proteinIds,
    List<int>? selectedOptionIds,
  }) async {
    final updated = await ref
        .read(phase7RepositoryProvider)
        .addCartItem(
          storeId: storeId,
          productId: productId,
          menuItemId: menuItemId,
          quantity: quantity,
          proteinIds: proteinIds,
          selectedOptionIds: selectedOptionIds,
        );
    final merged = _applyMutationCart(updated);
    state = AsyncValue.data(merged);
    return merged;
  }

  Future<CartModel> updateQuantity(int cartItemId, double quantity) async {
    if (quantity <= 0) {
      return removeItem(cartItemId);
    }
    final updated = await ref
        .read(phase7RepositoryProvider)
        .updateCartItem(cartItemId: cartItemId, quantity: quantity);
    final merged = _applyMutationCart(updated);
    state = AsyncValue.data(merged);
    return merged;
  }

  Future<CartModel> removeItem(int cartItemId) async {
    final updated = await ref
        .read(phase7RepositoryProvider)
        .removeCartItem(cartItemId);
    final merged = _applyMutationCart(updated);
    state = AsyncValue.data(merged);
    return merged;
  }

  Future<CartModel> clear() async {
    final updated = await ref.read(phase7RepositoryProvider).clearCart();
    final merged = _applyServerCart(updated);
    state = AsyncValue.data(merged);
    return merged;
  }

  Future<CartModel> applyCoupon(String code) async {
    final updated = await ref
        .read(phase7RepositoryProvider)
        .applyCoupon(code);
    final merged = _applyMutationCart(updated);
    state = AsyncValue.data(merged);
    return merged;
  }

  Future<CartModel> removeCoupon() async {
    final updated = await ref.read(phase7RepositoryProvider).removeCoupon();
    final merged = _applyMutationCart(updated);
    state = AsyncValue.data(merged);
    return merged;
  }

  Future<void> setSubstitutionPreference({
    required String preference,
    int? storeId,
  }) async {
    final previous = _selectedSubstitutionPref;
    final currentCart = state.asData?.value;
    _selectedSubstitutionPref = preference;
    if (currentCart != null) {
      state = AsyncValue.data(
        currentCart.copyWith(substitutionPreference: preference),
      );
    }
    try {
      final saved = await ref
          .read(phase7RepositoryProvider)
          .setSubstitutionPreference(preference: preference, storeId: storeId);
      _selectedSubstitutionPref = saved;
      final latest = state.asData?.value;
      if (latest != null) {
        state = AsyncValue.data(
          latest.copyWith(substitutionPreference: saved),
        );
      }
    } catch (_) {
      _selectedSubstitutionPref = previous;
      if (currentCart != null) {
        state = AsyncValue.data(
          currentCart.copyWith(substitutionPreference: previous),
        );
      }
      rethrow;
    }
  }

  Future<CartModel> switchStore(int storeId) async {
    final updated = await ref
        .read(phase7RepositoryProvider)
        .switchStore(storeId);
    final merged = _applyMutationCart(updated);
    state = AsyncValue.data(merged);
    return merged;
  }
}

final cartControllerProvider =
    AsyncNotifierProvider<CartController, CartModel>(CartController.new);

/// Selected checkout options passed between Delivery Options, Slots, and Review.
class CheckoutDraft {
  const CheckoutDraft({
    this.fulfillment = 'delivery',
    this.addressId,
    this.deliverySpeed = 'standard',
    this.scheduledFor,
  });

  final String fulfillment; // delivery | pickup
  final int? addressId;
  final String deliverySpeed; // standard | express
  final String? scheduledFor;

  CheckoutDraft copyWith({
    String? fulfillment,
    int? addressId,
    String? deliverySpeed,
    String? scheduledFor,
    bool clearSchedule = false,
  }) {
    return CheckoutDraft(
      fulfillment: fulfillment ?? this.fulfillment,
      addressId: addressId ?? this.addressId,
      deliverySpeed: deliverySpeed ?? this.deliverySpeed,
      scheduledFor: clearSchedule ? null : (scheduledFor ?? this.scheduledFor),
    );
  }
}

class CheckoutDraftNotifier extends Notifier<CheckoutDraft> {
  @override
  CheckoutDraft build() => const CheckoutDraft();

  void update(CheckoutDraft value) => state = value;
  void reset() => state = const CheckoutDraft();
}

final checkoutDraftProvider =
    NotifierProvider<CheckoutDraftNotifier, CheckoutDraft>(
      CheckoutDraftNotifier.new,
    );
