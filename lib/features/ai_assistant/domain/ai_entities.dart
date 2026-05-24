class AiConversationEntity {
  const AiConversationEntity({
    required this.id,
    required this.title,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final DateTime updatedAt;

  factory AiConversationEntity.fromJson(Map<String, dynamic> json) {
    return AiConversationEntity(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Conversation',
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}

class AiMessageEntity {
  const AiMessageEntity({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String role;
  final String content;
  final DateTime createdAt;

  bool get isUser => role == 'user';

  factory AiMessageEntity.fromJson(Map<String, dynamic> json) {
    return AiMessageEntity(
      id: json['id'] as String,
      role: json['role'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
