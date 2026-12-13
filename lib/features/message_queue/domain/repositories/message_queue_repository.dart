import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/queued_email.dart';

abstract class MessageQueueRepository {
  Future<Result<Paged<QueuedEmail>>> getEmails(ListParams params);
}
