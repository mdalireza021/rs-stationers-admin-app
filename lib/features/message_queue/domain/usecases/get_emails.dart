import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/queued_email.dart';
import '../repositories/message_queue_repository.dart';

class GetEmailsUseCase implements UseCase<Paged<QueuedEmail>, ListParams> {
  GetEmailsUseCase(this._repo);
  final MessageQueueRepository _repo;

  @override
  Future<Result<Paged<QueuedEmail>>> call(ListParams params) =>
      _repo.getEmails(params);
}
