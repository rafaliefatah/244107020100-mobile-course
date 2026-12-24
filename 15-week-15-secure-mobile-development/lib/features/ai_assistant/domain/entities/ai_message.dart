class AiMessage {
  const AiMessage({
    required this.role,
    required this.text,
    required this.createdAt,
  });

  final AiMessageRole role;
  final String text;
  final DateTime createdAt;
}

enum AiMessageRole { user, assistant }
