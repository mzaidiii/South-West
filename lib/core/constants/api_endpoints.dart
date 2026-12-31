/// API path constants matching `openapi.yaml` (v1.14.0) and Postman collection.
class ApiEndpoints {
  ApiEndpoints._();

  // Foundation
  static const String appConfig = '/app/config';

  // Authentication
  static const String authCheck = '/auth/check';
  static const String authRegister = '/auth/register';
  static const String authLogin = '/auth/login';
  static const String authOtpSend = '/auth/otp/send';
  static const String authOtpVerify = '/auth/otp/verify';
  static const String authLogout = '/auth/logout';

  // Stores & Location
  static const String stores = '/stores';
  static String storeDetail(int id) => '/stores/$id';
  static String storePickupSlots(int id) => '/stores/$id/pickup-slots';
  static String storeCateringSlots(int id) => '/stores/$id/catering-slots';
  static const String locationResolve = '/location/resolve';

  // Addresses
  static const String addresses = '/addresses';
  static String addressDetail(int id) => '/addresses/$id';
  static String addressSetDefault(int id) => '/addresses/$id/default';

  // Home & Kitchen
  static const String home = '/home';
  static const String kitchenMenu = '/kitchen-menu';
  static const String kitchenMenuCategories = '/kitchen-menu/categories';

  // Catering & Recipes
  static const String cateringProducts = '/catering/products';
  static const String recipes = '/recipes';
  static String recipeDetail(String slug) => '/recipes/$slug';
  static String recipeAddToCart(int id) => '/recipes/$id/add-to-cart';

  // Coupons & Weekly Specials
  static const String weeklySpecials = '/weekly-specials';
  static const String coupons = '/coupons';
  static const String couponsClipped = '/coupons/clipped';
  static String couponDetail(int id) => '/coupons/$id';
  static String couponClip(int id) => '/coupons/$id/clip';

  // Cart & Checkout (Phase 7)
  static const String cart = '/cart';
  static const String cartItems = '/cart/items';
  static String cartItemDetail(int id) => '/cart/items/$id';
  static const String cartCoupon = '/cart/coupon';
  static const String cartSubstitutionPreference =
      '/cart/substitution-preference';
  static const String cartSwitchStorePreview = '/cart/switch-store/preview';
  static const String cartSwitchStore = '/cart/switch-store';
  static const String checkoutQuote = '/checkout/quote';

  // Orders, Tracking, Curbside, Reorder & Refunds (Phase 8)
  static const String orders = '/orders';
  static const String ordersActive = '/orders/active';
  static String orderDetail(int id) => '/orders/$id';
  static String orderStatus(int id) => '/orders/$id/status';
  static String orderReceipt(int id) => '/orders/$id/receipt';
  static String orderCancel(int id) => '/orders/$id/cancel';
  static String orderReschedule(int id) => '/orders/$id/reschedule';
  static String orderItemSubstitution(int orderId, int itemId) =>
      '/orders/$orderId/items/$itemId/substitution';
  static String orderCurbside(int id) => '/orders/$id/curbside';
  static String orderArrived(int id) => '/orders/$id/arrived';
  static String orderPayment(int id) => '/orders/$id/payment';
  static String orderPaymentRetry(int id) => '/orders/$id/payment/retry';
  static String orderRefund(int id) => '/orders/$id/refund';
  static String orderReorderPreview(int id) => '/orders/$id/reorder/preview';
  static String orderReorder(int id) => '/orders/$id/reorder';
  static String orderPickupRating(int id) => '/orders/$id/pickup-rating';
  static String orderRating(int id) => '/orders/$id/rating';

  // Favorites, Recently Viewed, Stock Alerts & Lists (Phase 9)
  static const String favorites = '/favorites';
  static String favoriteItem(String itemType, int itemId) =>
      '/favorites/$itemType/$itemId';
  static const String favoritesAddToCart = '/favorites/add-to-cart';
  static const String recentlyViewed = '/recently-viewed';
  static const String stockAlerts = '/stock-alerts';
  static String stockAlertDetail(int id) => '/stock-alerts/$id';
  static const String lists = '/lists';
  static String listDetail(int id) => '/lists/$id';
  static String listItems(int id) => '/lists/$id/items';
  static String listItemDetail(int listId, int itemId) =>
      '/lists/$listId/items/$itemId';
  static String listAddToCart(int id) => '/lists/$id/add-to-cart';

  // Notifications & Push Devices (Phase 10)
  static const String notifications = '/notifications';
  static const String notificationsUnreadCount = '/notifications/unread-count';
  static const String notificationsReadAll = '/notifications/read-all';
  static String notificationRead(int id) => '/notifications/$id/read';
  static String notificationDetail(int id) => '/notifications/$id';
  static const String devices = '/devices';
  static String deviceDetail(String token) => '/devices/$token';
  static const String notificationPreferences = '/me/notification-preferences';

  // Catalog & Search
  static const String categories = '/categories';
  static String categoryProducts(int id) => '/categories/$id/products';
  static String productDetail(int id) => '/products/$id';
  static String productBarcode(String code) => '/products/barcode/$code';
  static const String search = '/search';
  static const String searchSuggest = '/search/suggest';
  static const String searchHistory = '/search/history';
  static const String searchPopular = '/search/popular';

  // Account (Phase 11)
  static const String me = '/me';
  static const String accountExport = '/account/export';
  static const String accountDeleteOtp = '/account/delete/otp';
  static const String account = '/account';

  // Help, Support & Legal (Phase 12)
  static const String supportTickets = '/support/tickets';
  static String supportTicketDetail(int id) => '/support/tickets/$id';
  static String supportTicketMessages(int id) =>
      '/support/tickets/$id/messages';
  static const String supportContact = '/support/contact';
  static const String helpTopics = '/help/topics';
  static const String helpArticles = '/help/articles';
  static const String legal = '/legal';
  static String legalPage(String slug) => '/legal/$slug';
}
