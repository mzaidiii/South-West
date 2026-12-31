import 'package:flutter_test/flutter_test.dart';
import 'package:south_west/features/catalog/data/models/catalog_models.dart';
import 'package:south_west/features/phase5/data/models/phase5_models.dart';
import 'package:south_west/features/phase7/data/models/phase7_models.dart';
import 'package:south_west/features/phase8/data/models/phase8_models.dart';

void main() {
  group('ProductItemModel (v1.14.0+ Dec 31 shape)', () {
    test('parses object rating with null average and count 0 without crashing', () {
      final p = ProductItemModel.fromJson({
        'id': 10,
        'name': 'Basmati Rice',
        'price': 12.99,
        'brand': null,
        'dietary': <dynamic>[],
        'rating': {'average': null, 'count': 0},
      });
      expect(p.rating, isNotNull);
      expect(p.rating!.average, isNull);
      expect(p.rating!.count, 0);
      expect(p.hasRating, isFalse);
      expect(p.brand, isNull);
      expect(p.dietary, isEmpty);
    });

    test('shows rating when average != null and count > 0, binds brand & dietary', () {
      final p = ProductItemModel.fromJson({
        'id': 11,
        'name': 'Organic Chickpeas',
        'price': 3.5,
        'brand': 'Southwest Farms',
        'dietary': ['Vegan', 'Gluten-Free'],
        'rating': {'average': 4.3, 'count': 120},
      });
      expect(p.hasRating, isTrue);
      expect(p.rating!.average, 4.3);
      expect(p.rating!.count, 120);
      expect(p.brand, 'Southwest Farms');
      expect(p.dietary, ['Vegan', 'Gluten-Free']);
    });
  });

  group('Phase 8 Order / Payment / Reorder samples (Dec 31)', () {
    test('GET /orders list item parses invoice_number and item_count', () {
      final order = OrderModel.fromJson({
        'id': 1,
        'invoice_number': 'WEB-ABC12345',
        'status': 'pending',
        'created_at': '2026-12-16T10:00:00+00:00',
        'store': {'id': 1, 'name': 'Main Store'},
        'fulfillment': 'pickup',
        'payment_method': 'cod',
        'item_count': 3,
        'total': 21.65,
        'currency': 'USD',
      });
      expect(order.displayNumber, 'WEB-ABC12345');
      expect(order.totalItemQuantity, 3);
      expect(order.storeName, 'Main Store');
      expect(order.totals.total, 21.65);
    });

    test('GET /orders/{id} parses timeline and action flags', () {
      final order = OrderModel.fromJson({
        'id': 1,
        'invoice_number': 'WEB-ABC12345',
        'status': 'pending',
        'store': {'id': 1, 'name': 'Main Store'},
        'fulfillment': 'pickup',
        'address': null,
        'payment_method': 'cod',
        'payment_status': 'pending',
        'totals': {
          'subtotal': 20.0,
          'tax': 1.65,
          'discount': 0.0,
          'total': 21.65,
          'currency': 'USD',
        },
        'items': <dynamic>[],
        'timeline': [
          {
            'status': 'placed',
            'label': 'Order Placed',
            'timestamp': '2026-12-16T10:00:00+00:00',
          },
        ],
        'can_cancel': true,
        'can_reorder': true,
        'can_retry_payment': false,
        'retry_payment_url': null,
      });
      expect(order.canCancel, isTrue);
      expect(order.canReorder, isTrue);
      expect(order.canRetryPayment, isFalse);
      expect(order.retryPaymentUrl, isNull);
      expect(order.timeline.length, 1);
      expect(order.timeline.first.label, 'Order Placed');
    });

    test('CurbsideVehicleModel parses spot and handed_over_at', () {
      final c = CurbsideVehicleModel.fromJson({
        'arrived_at': '2026-12-20 12:00:00',
        'acknowledged_at': null,
        'handed_over_at': '2026-12-20 12:05:00',
        'spot': 'Spot 4',
      });
      expect(c.arrivalSpot, 'Spot 4');
      expect(c.arrivedAt, '2026-12-20 12:00:00');
      expect(c.handedOverAt, '2026-12-20 12:05:00');
    });

    test('GET /orders/{id}/payment parses can_retry', () {
      final pay = OrderPaymentModel.fromJson({
        'order_id': 1,
        'status': 'failed',
        'amount': 25.0,
        'method': 'card',
        'can_retry': true,
        'hpp_url': null,
      });
      expect(pay.orderId, 1);
      expect(pay.canRetry, isTrue);
      expect(pay.status, 'failed');
    });

    test('POST /orders/{id}/reorder/preview parses mismatch & quantities', () {
      final preview = ReorderPreviewModel.fromJson({
        'order_id': 1,
        'store_id': 17,
        'cart_store_mismatch': true,
        'lines': [
          {
            'product_id': 1,
            'menu_item_id': null,
            'name': 'Basmati',
            'available': true,
            'old_price': 10.0,
            'current_price': 10.0,
            'quantity_requested': 2.0,
            'quantity_possible': 1.0,
            'reason': null,
          },
        ],
      });
      expect(preview.orderId, 1);
      expect(preview.storeId, 17);
      expect(preview.cartStoreMismatch, isTrue);
      expect(preview.lines.single.quantityRequested, 2.0);
      expect(preview.lines.single.quantityPossible, 1.0);
      expect(preview.lines.single.quantity, 2.0);
    });
  });

  group('CateringProductModel (Dec 31 live fields)', () {
    test('binds new catering fields and null rating safely', () {
      final item = CateringProductModel.fromJson({
        'id': 42,
        'name': 'Chicken Biryani Tray',
        'description': 'Aromatic basmati rice tray.',
        'category': 'Entrees',
        'price': 85.0,
        'compare_at_price': null,
        'images': ['https://example.com/1.jpg', 'https://example.com/2.jpg'],
        'serving_sizes': [
          {
            'label': 'Standard tray',
            'serves_min': 10,
            'serves_max': 15,
            'price': 85.0,
          },
        ],
        'min_order_quantity': 2,
        'customizable': false,
        'option_groups': <dynamic>[],
        'dietary': <dynamic>[],
        'rating': null,
        'advance_notice_days': 3,
      });
      expect(item.description, 'Aromatic basmati rice tray.');
      expect(item.category, 'Entrees');
      expect(item.images.length, 2);
      expect(item.servingSizes.single.label, 'Standard tray');
      expect(item.minOrderQuantity, 2);
      expect(item.customizable, isFalse);
      expect(item.hasRating, isFalse);
      expect(item.advanceNoticeDays, 3);
    });
  });

  group('CartModel substitution_preference', () {
    test('treats explicit null as unset with allow_all fallback', () {
      final cart = CartModel.fromJson({
        'store_id': 17,
        'items': <dynamic>[],
        'substitution_preference': null,
      });
      expect(cart.hasSubstitutionPreference, isFalse);
      expect(cart.substitutionPreference, 'allow_all');
    });

    test('preserves server preference when present', () {
      final cart = CartModel.fromJson({
        'store_id': 17,
        'items': <dynamic>[],
        'substitution_preference': 'ask_me',
      });
      expect(cart.hasSubstitutionPreference, isTrue);
      expect(cart.substitutionPreference, 'ask_me');
    });
  });
}
