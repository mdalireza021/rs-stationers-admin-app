class MessageTemplateSummary {
  const MessageTemplateSummary({
    required this.name,
    required this.description,
    required this.customized,
    required this.isActive,
    required this.subject,
    required this.updatedAt,
  });

  final String name;
  final String description;
  final bool customized;
  final bool isActive;
  final String? subject;
  final DateTime? updatedAt;
}
