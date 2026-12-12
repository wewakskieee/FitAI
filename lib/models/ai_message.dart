import 'user_profile.dart';

/// Role of a message inside FitAI AI Coach conversation history.
enum AiMessageRole {
  user,
  assistant,
  system;

  static AiMessageRole fromStorage(String? value) {
    return AiMessageRole.values.firstWhere(
      (r) => r.name == value,
      orElse: () => AiMessageRole.assistant,
    );
  }
}

/// Persistent AI Coach message stored in SQLite (`ai_conversations`).
class AiConversationMessage {
  const AiConversationMessage({
    required this.id,
    this.userId = UserProfile.defaultUserId,
    required this.role,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final AiMessageRole role;
  final String message;
  final DateTime createdAt;

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'user_id': userId,
      'role': role.name,
      'message': message,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory AiConversationMessage.fromDbMap(Map<String, Object?> map) {
    return AiConversationMessage(
      id: map['id'] as String? ?? '',
      userId: map['user_id'] as String? ?? UserProfile.defaultUserId,
      role: AiMessageRole.fromStorage(map['role'] as String?),
      message: map['message'] as String? ?? '',
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
