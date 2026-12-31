import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/addresses/data/models/address_model.dart';
import '../../features/addresses/presentation/screens/add_edit_address_screen.dart';
import '../../features/addresses/presentation/screens/addresses_list_screen.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/presentation/providers/auth_controller.dart';
import '../../features/auth/presentation/screens/auth_entry_screen.dart';
import '../../features/auth/presentation/screens/otp_verification_screen.dart';
import '../../features/auth/presentation/screens/password_login_screen.dart';
import '../../features/auth/presentation/screens/setup_loading_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/catalog/presentation/screens/barcode_scanner_screen.dart';
import '../../features/catalog/presentation/screens/category_products_screen.dart';
import '../../features/catalog/presentation/screens/conditional_product_info_screen.dart';
import '../../features/catalog/presentation/screens/search_screen.dart';
import '../../features/home/presentation/home_shell_screen.dart';
import '../../features/phase5/data/models/phase5_models.dart';
import '../../features/phase5/presentation/catering_date_time_picker_screen.dart';
import '../../features/phase5/presentation/catering_landing_screen.dart';
import '../../features/phase5/presentation/catering_product_detail_screen.dart';
import '../../features/phase5/presentation/kitchen_customize_screen.dart';
import '../../features/phase5/presentation/kitchen_menu_screen.dart';
import '../../features/phase5/presentation/recipes_screens.dart';
import '../../features/phase6/data/models/phase6_models.dart';
import '../../features/phase6/presentation/coupons_screens.dart';
import '../../features/phase6/presentation/weekly_specials_screens.dart';
import '../../features/phase7/presentation/cart_screen.dart';
import '../../features/phase7/presentation/checkout_screens.dart';
import '../../features/phase8/data/models/phase8_models.dart';
import '../../features/phase8/presentation/curbside_screens.dart';
import '../../features/phase8/presentation/order_detail_screens.dart';
import '../../features/phase8/presentation/reorder_screens.dart';
import '../../features/phase8/presentation/substitution_screens.dart';
import '../../features/phase9/presentation/favorites_screen.dart';
import '../../features/phase9/presentation/recently_viewed_screen.dart';
import '../../features/phase9/presentation/shopping_lists_screens.dart';
import '../../features/phase9/presentation/stock_alerts_screens.dart';
import '../../features/phase10/data/models/phase10_models.dart';
import '../../features/phase10/presentation/notification_preferences_screens.dart';
import '../../features/phase10/presentation/notifications_screens.dart';
import '../../features/phase11/presentation/profile_screens.dart';
import '../../features/phase11/presentation/support_legal_screens.dart';
import '../../features/stores/data/models/store_models.dart';
import '../../features/stores/presentation/screens/location_permission_screen.dart';
import '../../features/stores/presentation/screens/outside_service_area_screen.dart';
import '../../features/stores/presentation/screens/store_detail_screen.dart';
import '../../features/stores/presentation/screens/store_selected_screen.dart';
import '../../features/stores/presentation/screens/stores_locator_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = ValueNotifier<int>(0);
  ref.listen<AuthState>(authControllerProvider, (previous, next) {
    if (previous?.status != next.status) {
      refreshNotifier.value++;
    }
  });
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      // Redirect to welcome only if an active session expires while inside app screens.
      if (authState.status == AuthStatus.unauthenticated &&
          location == '/home') {
        return '/welcome';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/auth/entry',
        builder: (context, state) {
          final modeParam = state.uri.queryParameters['mode'];
          final mode = modeParam == 'login'
              ? AuthEntryMode.login
              : AuthEntryMode.signup;
          return AuthEntryScreen(mode: mode);
        },
      ),
      GoRoute(
        path: '/auth/password',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? const {};
          return PasswordLoginScreen(
            channel: (extra['channel'] as AuthChannel?) ?? AuthChannel.email,
            identifier: (extra['identifier'] as String?) ?? '',
            displayContact: (extra['displayContact'] as String?) ?? '',
          );
        },
      ),
      GoRoute(
        path: '/auth/otp',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? const {};
          return OtpVerificationScreen(
            channel: (extra['channel'] as AuthChannel?) ?? AuthChannel.email,
            identifier: (extra['identifier'] as String?) ?? '',
            displayContact: (extra['displayContact'] as String?) ?? '',
            initialResendSeconds:
                (extra['resendAfterSeconds'] as int?) ?? 30,
            initialTestCode: extra['testCode'] as String?,
          );
        },
      ),
      GoRoute(
        path: '/auth/setup-loading',
        builder: (context, state) => const SetupLoadingScreen(),
      ),
      GoRoute(
        path: '/legal/:slug',
        builder: (context, state) {
          final slug = state.pathParameters['slug'] ?? 'legal';
          final title = (state.extra as String?) ?? 'Legal Notice';
          return LegalContentScreen(slug: slug, fallbackTitle: title);
        },
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeShellScreen(),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) {
          final type = state.uri.queryParameters['type'] ?? 'all';
          return SearchScreen(initialType: type);
        },
      ),
      GoRoute(
        path: '/barcode-scanner',
        builder: (context, state) => const BarcodeScannerScreen(),
      ),
      GoRoute(
        path: '/product-info',
        builder: (context, state) {
          final args = state.extra as ConditionalProductInfoArgs;
          return ConditionalProductInfoScreen(args: args);
        },
      ),
      GoRoute(
        path: '/categories/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          final name = (state.extra as String?) ?? 'Products';
          return CategoryProductsScreen(categoryId: id, categoryName: name);
        },
      ),
      GoRoute(
        path: '/stores',
        builder: (context, state) => const StoresLocatorScreen(),
      ),
      GoRoute(
        path: '/stores/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return StoreDetailScreen(storeId: id);
        },
      ),
      GoRoute(
        path: '/stores/:id/selected',
        builder: (context, state) {
          final store = state.extra as StoreModel?;
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return StoreSelectedScreen(
            store: store ?? StoreModel(id: id, name: 'Selected Store'),
          );
        },
      ),
      GoRoute(
        path: '/location-permission',
        builder: (context, state) => const LocationPermissionScreen(),
      ),
      GoRoute(
        path: '/outside-service-area',
        builder: (context, state) => OutsideServiceAreaScreen(
          addressLabel: state.extra as String?,
        ),
      ),
      GoRoute(
        path: '/addresses',
        builder: (context, state) => const AddressesListScreen(),
      ),
      GoRoute(
        path: '/addresses/add',
        builder: (context, state) => const AddEditAddressScreen(),
      ),
      GoRoute(
        path: '/addresses/edit',
        builder: (context, state) => AddEditAddressScreen(
          existing: state.extra as AddressModel?,
        ),
      ),
      // Phase 5: Kitchen Customization, Catering & Recipes
      GoRoute(
        path: '/kitchen',
        builder: (context, state) => const KitchenMenuScreen(),
      ),
      GoRoute(
        path: '/kitchen/customize',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return KitchenCustomizeScreen(
            item: extra['item'] as KitchenMenuItemModel,
            globalProteins:
                (extra['globalProteins'] as List<MenuOptionItemModel>?) ??
                const [],
          );
        },
      ),
      GoRoute(
        path: '/catering',
        builder: (context, state) => const CateringLandingScreen(),
      ),
      GoRoute(
        path: '/catering/detail',
        builder: (context, state) => CateringProductDetailScreen(
          item: state.extra as CateringProductModel,
        ),
      ),
      GoRoute(
        path: '/catering/schedule',
        builder: (context, state) => CateringDateTimePickerScreen(
          advanceNoticeDays: (state.extra as int?) ?? 7,
        ),
      ),
      GoRoute(
        path: '/recipes',
        builder: (context, state) => const RecipesListScreen(),
      ),
      GoRoute(
        path: '/recipes/select-ingredients',
        builder: (context, state) => RecipeSelectIngredientsScreen(
          recipe: state.extra as RecipeModel,
        ),
      ),
      GoRoute(
        path: '/recipes/substitute',
        builder: (context, state) => RecipeSubstituteScreen(
          ingredient: state.extra as RecipeIngredientModel,
        ),
      ),
      GoRoute(
        path: '/recipes/:slug',
        builder: (context, state) => RecipeDetailScreen(
          slug: state.pathParameters['slug'] ?? '',
        ),
      ),
      // Phase 6: Coupons & Weekly Specials
      GoRoute(
        path: '/coupons',
        builder: (context, state) => const CouponsScreen(),
      ),
      GoRoute(
        path: '/coupons/min-spend',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return CouponMinSpendScreen(
            coupon: extra['coupon'] as CouponModel,
            currentSubtotal: (extra['subtotal'] as num?)?.toDouble() ?? 0,
          );
        },
      ),
      GoRoute(
        path: '/coupons/conflict',
        builder: (context, state) => CouponConflictScreen(
          coupons: (state.extra as List<CouponModel>?) ?? const [],
        ),
      ),
      GoRoute(
        path: '/coupons/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return CouponDetailScreen(
            couponId: id,
            initial: state.extra as CouponModel?,
          );
        },
      ),
      GoRoute(
        path: '/weekly-specials',
        builder: (context, state) => const WeeklySpecialsScreen(),
      ),
      GoRoute(
        path: '/weekly-specials/detail',
        builder: (context, state) => SpecialDetailScreen(
          item: state.extra as WeeklySpecialModel,
        ),
      ),
      // Phase 7: Cart, Checkout & Store Switch
      GoRoute(
        path: '/cart',
        builder: (context, state) => const CartScreen(),
      ),
      GoRoute(
        path: '/checkout/delivery',
        builder: (context, state) => const CheckoutDeliveryOptionsScreen(),
      ),
      GoRoute(
        path: '/checkout/pickup-slots',
        builder: (context, state) => const CheckoutPickupSlotsScreen(),
      ),
      GoRoute(
        path: '/checkout/review',
        builder: (context, state) => const CheckoutReviewScreen(),
      ),
      GoRoute(
        path: '/cart/switch-store',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return StoreSwitchReviewScreen(
            targetStoreId: extra['storeId'] as int,
            targetStoreName: (extra['storeName'] as String?) ?? 'New Store',
          );
        },
      ),
      // Phase 8: Orders, Tracking, Curbside, Reorder, Substitutions & Refunds
      GoRoute(
        path: '/orders/history',
        builder: (context, state) => const ReorderHistoryScreen(),
      ),
      GoRoute(
        path: '/orders/:id/confirmed',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return OrderConfirmedScreen(
            orderId: id,
            initialOrder: state.extra as OrderModel?,
          );
        },
      ),
      GoRoute(
        path: '/orders/:id/status',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return OrderStatusScreen(orderId: id);
        },
      ),
      GoRoute(
        path: '/orders/:id/receipt',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return OrderReceiptScreen(orderId: id);
        },
      ),
      GoRoute(
        path: '/orders/:id/refund',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return RefundStatusScreen(orderId: id);
        },
      ),
      GoRoute(
        path: '/orders/:id/curbside',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return CurbsideFlowScreen(
            orderId: id,
            initialOrder: state.extra as OrderModel?,
          );
        },
      ),
      GoRoute(
        path: '/orders/:id/reorder/added',
        builder: (context, state) => ReorderAddedScreen(
          result: state.extra as ReorderResultModel,
        ),
      ),
      GoRoute(
        path: '/orders/:id/reorder',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return ReorderPreviewScreen(
            orderId: id,
            initialOrder: state.extra as OrderModel?,
          );
        },
      ),
      GoRoute(
        path: '/orders/:id/items/:itemId/substitution',
        builder: (context, state) {
          final orderId = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          final itemId =
              int.tryParse(state.pathParameters['itemId'] ?? '') ?? 0;
          return SubstitutionReviewScreen(
            orderId: orderId,
            itemId: itemId,
            item: state.extra as OrderItemModel?,
          );
        },
      ),
      GoRoute(
        path: '/orders/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return OrderDetailScreen(orderId: id);
        },
      ),
      // Phase 9: Favorites, Stock Alerts, Shopping Lists & Recently Viewed
      GoRoute(
        path: '/favorites',
        builder: (context, state) => const FavoritesScreen(),
      ),
      GoRoute(
        path: '/stock-alerts',
        builder: (context, state) => const StockAlertsListScreen(),
      ),
      GoRoute(
        path: '/stock-alerts/new',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          return NotifyMeScreen(
            productId: extra['productId'] as int,
            productName: (extra['name'] as String?) ?? 'Product',
            image: extra['image'] as String?,
          );
        },
      ),
      GoRoute(
        path: '/lists',
        builder: (context, state) => const ShoppingListsScreen(),
      ),
      GoRoute(
        path: '/lists/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return ShoppingListDetailScreen(listId: id);
        },
      ),
      GoRoute(
        path: '/recently-viewed',
        builder: (context, state) => const RecentlyViewedScreen(),
      ),
      // Phase 10: Notifications & Push Devices
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsInboxScreen(),
      ),
      GoRoute(
        path: '/notifications/detail',
        builder: (context, state) => NotificationDetailScreen(
          notification: state.extra as AppNotificationModel,
        ),
      ),
      GoRoute(
        path: '/notifications/permission',
        builder: (context, state) => const PushPermissionScreen(),
      ),
      GoRoute(
        path: '/notifications/preferences',
        builder: (context, state) => const NotificationPreferencesScreen(),
      ),
      // Phases 11 & 12: Account, Profile, Settings, Help, Support & Legal
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/profile/appearance',
        builder: (context, state) => const AppearanceScreen(),
      ),
      GoRoute(
        path: '/profile/terms',
        builder: (context, state) => const TermsPrivacyScreen(),
      ),
      GoRoute(
        path: '/profile/delete',
        builder: (context, state) => const DeleteAccountScreen(),
      ),
      GoRoute(
        path: '/help',
        builder: (context, state) => const HelpCenterScreen(),
      ),
      GoRoute(
        path: '/support/tickets',
        builder: (context, state) => const SupportTicketsScreen(),
      ),
      GoRoute(
        path: '/support/tickets/:id',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return SupportTicketDetailScreen(ticketId: id);
        },
      ),
    ],
  );
});
