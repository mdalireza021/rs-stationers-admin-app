import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/queued_email.dart';
import '../../domain/repositories/message_queue_repository.dart';
import '../datasources/message_queue_remote_data_source.dart';

class MessageQueueRepositoryImpl implements MessageQueueRepository {
  MessageQueueRepositoryImpl(this._remote);
  final MessageQueueRemoteDataSource _remote;

  @override
  Future<Result<Paged<QueuedEmail>>> getEmails(ListParams params) =>
      guard(() => _remote.getEmails(params));
}
