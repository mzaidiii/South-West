import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import 'models/phase10_models.dart';

/// Repository wrapping all 9 Phase 10 operations (8 paths) from `openapi.yaml`
/// v1.14.0 (all require `BearerAuth`).
class Phase10Repository {
  Phase10Repository(this._dio);

  final Dio _dio;

  Future<List<AppNotificationModel>> listNotifications() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.notifications,
      );
      final data = res.data?['data'];
      List<dynamic>? raw;
      if (data is List) {
        raw = data;
      } else if (data is Map<String, dynamic>) {
        final nested = data['items'] ?? data['notifications'] ?? data['data'];
        if (nested is List) raw = nested;
      }
      if (raw == null) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(AppNotificationModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.notificationsUnreadCount,
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return ((data['count'] ?? data['unread_count']) as num?)?.toInt() ?? 0;
      }
      if (data is num) return data.toInt();
      return 0;
    } on DioException {
      return 0;
    }
  }

  Future<void> markAllRead() async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.notificationsReadAll);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> markRead(int id) async {
    try {
      await _dio.post<Map<String, dynamic>>(ApiEndpoints.notificationRead(id));
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteNotification(int id) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.notificationDetail(id),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> registerDevice({
    required String platform, // ios | android
    required String token,
    String? appVersion,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.devices,
        data: {
          'platform': platform,
          'token': token,
          if (appVersion != null && appVersion.isNotEmpty)
            'app_version': appVersion,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteDevice(String token) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.deviceDetail(Uri.encodeComponent(token)),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<NotificationPreferencesModel> getPreferences() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.notificationPreferences,
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return NotificationPreferencesModel.fromJson(data);
      }
      return const NotificationPreferencesModel();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<NotificationPreferencesModel> updatePreferences(
    NotificationPreferencesModel prefs,
  ) async {
    try {
      final res = await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.notificationPreferences,
        data: prefs.toJson(),
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return NotificationPreferencesModel.fromJson(data);
      }
      return prefs;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final phase10RepositoryProvider = Provider<Phase10Repository>((ref) {
  return Phase10Repository(ref.watch(dioProvider));
});
