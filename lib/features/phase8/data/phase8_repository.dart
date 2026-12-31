import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'models/phase8_models.dart';

/// Repository wrapping all 17 `/orders*` paths (20 operations) from
/// `openapi.yaml` v1.14.0 (all require `BearerAuth`).
class Phase8Repository {
  Phase8Repository(this._dio);

  final Dio _dio;

  List<OrderModel> _parseOrderList(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(OrderModel.fromJson)
          .toList();
    }
    if (data is Map<String, dynamic>) {
      final rawItems = data['items'] ?? data['orders'] ?? data['data'];
      if (rawItems is List) {
        return rawItems
            .whereType<Map<String, dynamic>>()
            .map(OrderModel.fromJson)
            .toList();
      }
    }
    return const [];
  }

  Future<List<OrderModel>> listOrders({
    String? status,
    String? query,
    int page = 1,
    int perPage = 30,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.orders,
        queryParameters: {
          if (status != null && status.isNotEmpty) 'status': status,
          if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
          'page': page,
          'per_page': perPage,
        },
      );
      return _parseOrderList(res.data?['data']);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<OrderModel>> getActiveOrders() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.ordersActive,
      );
      return _parseOrderList(res.data?['data']);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<OrderModel> getOrderDetail(int orderId) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.orderDetail(orderId),
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return OrderModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.notFound,
        message: 'Order not found.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// Places an order with required `Idempotency-Key` header (reuse on retry).
  Future<OrderModel> placeOrder({
    required String idempotencyKey,
    required int storeId,
    required String paymentMethod, // card | cod
    required String fulfillment, // pickup | delivery
    int? addressId,
    double? expectedTotal,
    bool insulatedPackaging = false,
    String deliverySpeed = 'standard',
    String? scheduledFor,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.orders,
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
        data: {
          'store_id': storeId,
          'payment_method': paymentMethod,
          'fulfillment': fulfillment,
          'address_id': ?addressId,
          'expected_total': ?expectedTotal,
          'insulated_packaging': insulatedPackaging,
          if (fulfillment == 'delivery') 'delivery_speed': deliverySpeed,
          'scheduled_for': ?scheduledFor,
        },
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return OrderModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.serverError,
        message: 'Invalid order placement response.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// Lightweight order status poll with `If-None-Match` (`ETag` / `304`).
  Future<OrderStatusPollResult> pollOrderStatus(
    int orderId, {
    String? etag,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.orderStatus(orderId),
        options: Options(
          headers: {if (etag != null && etag.isNotEmpty) 'If-None-Match': etag},
          validateStatus: (code) =>
              code != null && ((code >= 200 && code < 300) || code == 304),
        ),
      );
      final newEtag = res.headers.value('etag');
      if (res.statusCode == 304) {
        return OrderStatusPollResult(notModified: true, etag: newEtag ?? etag);
      }
      final data = res.data?['data'];
      final map = data is Map<String, dynamic> ? data : const <String, dynamic>{};
      final driverMap = map['driver'] is Map<String, dynamic>
          ? map['driver'] as Map<String, dynamic>
          : null;
      final curbsideMap = map['curbside'] is Map<String, dynamic>
          ? map['curbside'] as Map<String, dynamic>
          : null;
      final rawSteps = map['steps'];
      final stepsList = rawSteps is List
          ? rawSteps.map((e) => e.toString()).toList()
          : const <String>[];
      return OrderStatusPollResult(
        notModified: false,
        etag: newEtag,
        invoiceNumber: map['invoice_number']?.toString(),
        status: map['status']?.toString(),
        label: map['label']?.toString(),
        stepIndex: (map['step_index'] as num?)?.toInt(),
        steps: stepsList,
        pickupSlot: map['pickup_slot']?.toString(),
        curbside: curbsideMap != null
            ? CurbsideVehicleModel.fromJson(curbsideMap)
            : null,
        updatedAt: map['updated_at']?.toString(),
        etaMinutes: ((map['eta_minutes'] ?? map['eta_minutes_min']) as num?)
            ?.toInt(),
        statusMessage: (map['status_message'] ?? map['message']) as String?,
        driverName: (map['driver_name'] ?? driverMap?['name']) as String?,
        driverVehicle:
            (map['driver_vehicle'] ?? driverMap?['vehicle']) as String?,
        stopsAway: (map['stops_away'] as num?)?.toInt(),
        raw: map,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Uint8List> downloadReceiptPdf(int orderId) async {
    try {
      final res = await _dio.get<List<int>>(
        ApiEndpoints.orderReceipt(orderId),
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Accept': 'application/pdf'},
        ),
      );
      return Uint8List.fromList(res.data ?? const []);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> cancelOrder(int orderId, {String? reason}) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.orderCancel(orderId),
        data: {if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim()},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> rescheduleOrder(int orderId, {required String scheduledFor}) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.orderReschedule(orderId),
        data: {'scheduled_for': scheduledFor},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> respondToSubstitution({
    required int orderId,
    required int itemId,
    required bool accept,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.orderItemSubstitution(orderId, itemId),
        data: {'accept': accept},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<CurbsideVehicleModel> updateCurbside({
    required int orderId,
    required String make,
    required String color,
    String? plateLast4,
    String? arrivalSpot,
  }) async {
    final trimmedPlate = plateLast4?.trim() ?? '';
    try {
      final res = await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.orderCurbside(orderId),
        data: {
          'make': make.trim(),
          'color': color.trim(),
          if (trimmedPlate.isNotEmpty) 'plate_last4': trimmedPlate,
          if (arrivalSpot != null && arrivalSpot.trim().isNotEmpty)
            'arrival_spot': arrivalSpot.trim(),
        },
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return CurbsideVehicleModel.fromJson(data);
      }
      return CurbsideVehicleModel(
        make: make.trim(),
        color: color.trim(),
        plateLast4: trimmedPlate.isNotEmpty ? trimmedPlate : null,
        arrivalSpot: arrivalSpot?.trim(),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<String?> markArrived(int orderId) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.orderArrived(orderId),
      );
      final data = res.data?['data'];
      return data is Map<String, dynamic> ? data['arrived_at'] as String? : null;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<OrderPaymentModel> getOrderPaymentStatus(int orderId) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.orderPayment(orderId),
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return OrderPaymentModel.fromJson(data);
      }
      return const OrderPaymentModel(status: 'unknown');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<String?> retryOrderPayment(int orderId) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.orderPaymentRetry(orderId),
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return (data['hpp_url'] ?? data['payment_url'] ?? data['url']) as String?;
      }
      return null;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<OrderRefundModel> getRefundStatus(int orderId) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.orderRefund(orderId),
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return OrderRefundModel.fromJson(data);
      }
      return const OrderRefundModel(status: 'none');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ReorderPreviewModel> previewReorder(int orderId) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.orderReorderPreview(orderId),
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return ReorderPreviewModel.fromJson(data);
      }
      return const ReorderPreviewModel();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<ReorderResultModel> reorder(
    int orderId, {
    bool replaceCart = false,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.orderReorder(orderId),
        data: {'replace_cart': replaceCart},
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return ReorderResultModel.fromJson(data);
      }
      return const ReorderResultModel();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> ratePickupOrder({
    required int orderId,
    required int rating,
    String? comment,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.orderPickupRating(orderId),
        data: {
          'rating': rating,
          if (comment != null && comment.trim().isNotEmpty)
            'comment': comment.trim(),
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> rateOrder({
    required int orderId,
    required int overall,
    int? itemsRating,
    int? deliveryRating,
    String? comment,
    List<String>? tags,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.orderRating(orderId),
        data: {
          'overall': overall,
          'items_rating': ?itemsRating,
          'delivery_rating': ?deliveryRating,
          if (comment != null && comment.trim().isNotEmpty)
            'comment': comment.trim(),
          if (tags != null && tags.isNotEmpty) 'tags': tags,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final phase8RepositoryProvider = Provider<Phase8Repository>((ref) {
  return Phase8Repository(ref.watch(dioProvider));
});
