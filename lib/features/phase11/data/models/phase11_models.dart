/// Phase 11 & 12 models for Support Tickets, Help Center, Support Contact,
/// and Legal Pages matching `openapi.yaml` v1.14.0.
library;

class SupportMessageModel {
  const SupportMessageModel({
    required this.id,
    required this.message,
    this.senderType = 'customer',
    this.createdAt,
  });

  final int id;
  final String message;
  final String senderType; // customer | staff
  final String? createdAt;

  bool get isCustomer => senderType.toLowerCase() == 'customer';

  factory SupportMessageModel.fromJson(Map<String, dynamic> json) {
    return SupportMessageModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      message: (json['message'] ?? json['body'] ?? '').toString(),
      senderType: (json['sender_type'] ?? json['sender'] ?? 'customer')
          .toString(),
      createdAt: json['created_at'] as String?,
    );
  }
}

class SupportTicketModel {
  const SupportTicketModel({
    required this.id,
    required this.subject,
    required this.status,
    this.orderId,
    this.createdAt,
    this.messages = const [],
  });

  final int id;
  final String subject;
  final String status;
  final int? orderId;
  final String? createdAt;
  final List<SupportMessageModel> messages;

  bool get isClosed => status.toLowerCase() == 'closed';

  factory SupportTicketModel.fromJson(Map<String, dynamic> json) {
    final rawMsgs = json['messages'];
    return SupportTicketModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      subject: (json['subject'] ?? 'Support Ticket').toString(),
      status: (json['status'] ?? 'open').toString(),
      orderId: (json['order_id'] as num?)?.toInt(),
      createdAt: json['created_at'] as String?,
      messages: rawMsgs is List
          ? rawMsgs
                .whereType<Map<String, dynamic>>()
                .map(SupportMessageModel.fromJson)
                .toList()
          : const [],
    );
  }
}

class SupportContactModel {
  const SupportContactModel({
    this.phone,
    this.email,
    this.hours,
    this.chatAvailable = false,
  });

  final String? phone;
  final String? email;
  final String? hours;
  final bool chatAvailable;

  factory SupportContactModel.fromJson(Map<String, dynamic> json) {
    return SupportContactModel(
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      hours: json['hours'] as String?,
      chatAvailable: (json['chat_available'] ?? json['chat']) as bool? ?? false,
    );
  }
}

class HelpTopicModel {
  const HelpTopicModel({
    required this.title,
    this.slug,
    this.description,
  });

  final String title;
  final String? slug;
  final String? description;

  factory HelpTopicModel.fromJson(Map<String, dynamic> json) {
    return HelpTopicModel(
      title: (json['title'] ?? json['name'] ?? 'Topic').toString(),
      slug: json['slug'] as String?,
      description: (json['description'] ?? json['summary']) as String?,
    );
  }
}

class HelpArticleModel {
  const HelpArticleModel({
    required this.title,
    this.snippet,
    this.body,
  });

  final String title;
  final String? snippet;
  final String? body;

  factory HelpArticleModel.fromJson(Map<String, dynamic> json) {
    return HelpArticleModel(
      title: (json['title'] ?? 'Article').toString(),
      snippet: (json['snippet'] ?? json['summary']) as String?,
      body: json['body'] as String?,
    );
  }
}

class LegalPageModel {
  const LegalPageModel({
    required this.slug,
    required this.title,
    this.content,
    this.updatedAt,
  });

  final String slug;
  final String title;
  final String? content;
  final String? updatedAt;

  factory LegalPageModel.fromJson(Map<String, dynamic> json) {
    return LegalPageModel(
      slug: (json['slug'] ?? '').toString(),
      title: (json['title'] ?? json['slug'] ?? 'Legal').toString(),
      content: (json['content'] ?? json['body']) as String?,
      updatedAt: json['updated_at'] as String?,
    );
  }
}
