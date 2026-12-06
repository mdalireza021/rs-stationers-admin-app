class QueuedEmail {
  const QueuedEmail({
    required this.queuedEmailId,
    required this.template,
    required this.status,
    required this.to,
    required this.toName,
    required this.subject,
    required this.orderId,
    required this.sentTries,
    required this.lastError,
    required this.createdAt,
  });

  final int queuedEmailId;
  final String template;
  final String status;
  final String to;
  final String? toName;
  final String subject;
  final int? orderId;
  final int sentTries;
  final String? lastError;
  final DateTime? createdAt;
}
