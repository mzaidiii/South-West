import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../auth/data/models/customer_model.dart';
import 'models/phase11_models.dart';

/// Repository wrapping the final 13 endpoints for Phases 11 & 12:
/// - Account (`PUT /me`, `GET /account/export`, `POST /account/delete/otp`, `DELETE /account`)
/// - Support (`GET`/`POST /support/tickets`, `GET /{id}`, `POST /{id}/messages`, `GET /support/contact`)
/// - Help (`GET /help/topics`, `GET /help/articles`)
/// - Legal (`GET /legal`, `GET /legal/{slug}`)
class Phase11Repository {
  Phase11Repository(this._dio);

  final Dio _dio;

  // ---- Phase 11: Account ----
  Future<CustomerModel> updateProfile({
    required String name,
    String? email,
    String? phone,
  }) async {
    try {
      final res = await _dio.put<Map<String, dynamic>>(
        ApiEndpoints.me,
        data: {
          'name': name.trim(),
          if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        },
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return CustomerModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.serverError,
        message: 'Could not update profile.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Map<String, dynamic>> exportAccountData() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.accountExport,
      );
      final data = res.data?['data'];
      return data is Map<String, dynamic> ? data : const {};
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<({String? sentTo, String? testCode})> sendDeleteAccountOtp() async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.accountDeleteOtp,
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return (
          sentTo: data['sent_to'] as String?,
          testCode: data['test_code'] as String?,
        );
      }
      return (sentTo: null, testCode: null);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> deleteAccount({String? password, String? code}) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.account,
        data: {
          if (password != null && password.isNotEmpty) 'password': password,
          if (code != null && code.isNotEmpty) 'code': code,
        },
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ---- Phase 12: Support & Help ----
  Future<List<SupportTicketModel>> listSupportTickets() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.supportTickets,
      );
      final data = res.data?['data'];
      final raw = data is Map<String, dynamic>
          ? (data['items'] ?? data['tickets'])
          : data;
      if (raw is List) {
        return raw
            .whereType<Map<String, dynamic>>()
            .map(SupportTicketModel.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<SupportTicketModel> createSupportTicket({
    required String subject,
    required String message,
    int? orderId,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.supportTickets,
        data: {
          'subject': subject.trim(),
          'message': message.trim(),
          'order_id': ?orderId,
        },
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return SupportTicketModel.fromJson(data);
      }
      return SupportTicketModel(id: 0, subject: subject.trim(), status: 'open');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<SupportTicketModel> getSupportTicket(int id) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.supportTicketDetail(id),
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return SupportTicketModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.notFound,
        message: 'Ticket not found.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<SupportTicketModel> replyToSupportTicket({
    required int ticketId,
    required String message,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.supportTicketMessages(ticketId),
        data: {'message': message.trim()},
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return SupportTicketModel.fromJson(data);
      }
      return await getSupportTicket(ticketId);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<SupportContactModel> getSupportContact() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.supportContact,
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return SupportContactModel.fromJson(data);
      }
      return const SupportContactModel();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<({List<HelpTopicModel> topics, SupportContactModel contact})>
  getHelpTopics() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.helpTopics,
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = res.data?['data'];
      final topics = <HelpTopicModel>[];
      SupportContactModel contact = const SupportContactModel();
      if (data is Map<String, dynamic>) {
        final rawTopics = data['topics'] ?? data['items'];
        if (rawTopics is List) {
          topics.addAll(
            rawTopics
                .whereType<Map<String, dynamic>>()
                .map(HelpTopicModel.fromJson),
          );
        }
        final rawContact = data['contact'];
        if (rawContact is Map<String, dynamic>) {
          contact = SupportContactModel.fromJson(rawContact);
        }
      } else if (data is List) {
        topics.addAll(
          data.whereType<Map<String, dynamic>>().map(HelpTopicModel.fromJson),
        );
      }
      return (topics: topics, contact: contact);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<HelpArticleModel>> searchHelpArticles(String query) async {
    final q = query.trim();
    if (q.length < 2) return const [];
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.helpArticles,
        queryParameters: {'q': q},
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = res.data?['data'];
      final raw = data is Map<String, dynamic>
          ? (data['articles'] ?? data['items'])
          : data;
      if (raw is List) {
        return raw
            .whereType<Map<String, dynamic>>()
            .map(HelpArticleModel.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ---- Phase 12: Legal ----
  Future<List<LegalPageModel>> listLegalPages() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.legal,
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = res.data?['data'];
      final raw = data is Map<String, dynamic>
          ? (data['pages'] ?? data['items'])
          : data;
      if (raw is List) {
        return raw
            .whereType<Map<String, dynamic>>()
            .map(LegalPageModel.fromJson)
            .toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<LegalPageModel> getLegalPage(String slug) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.legalPage(slug),
        options: Options(extra: const {'skipAuth': true}),
      );
      final data = res.data?['data'];
      if (data is Map<String, dynamic>) {
        return LegalPageModel.fromJson(data);
      }
      throw const ApiException(
        errorCode: ApiErrorCodes.notFound,
        message: 'Legal page not found.',
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}

final phase11RepositoryProvider = Provider<Phase11Repository>((ref) {
  return Phase11Repository(ref.watch(dioProvider));
});
