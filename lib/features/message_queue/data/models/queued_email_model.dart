import '../../../../core/format.dart';
import '../../domain/entities/queued_email.dart';

class QueuedEmailModel extends QueuedEmail {
  const QueuedEmailModel({
    required super.queuedEmailId,
    required super.template,
    required super.status,
    required super.to,
    required super.toName,
    required super.subject,
    required super.orderId,
    required super.sentTries,
    required super.lastError,
    required super.createdAt,
  });

  factory QueuedEmailModel.fromJson(Map<String, dynamic> j) => QueuedEmailModel(
    queuedEmailId: (j['queuedEmailId'] as num).toInt(),
    template: j['template'] as String,
    status: j['status'] as String,
    to: j['to'] as String,
    toName: j['toName'] as String?,
    subject: j['subject'] as String,
    orderId: (j['orderId'] as num?)?.toInt(),
    sentTries: (j['sentTries'] as num).toInt(),
    lastError: j['lastError'] as String?,
    createdAt: parseDate(j['createdAt']),
  );
}
