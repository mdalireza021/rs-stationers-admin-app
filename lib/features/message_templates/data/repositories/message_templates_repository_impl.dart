import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/message_template_summary.dart';
import '../../domain/repositories/message_templates_repository.dart';
import '../datasources/message_templates_remote_data_source.dart';

class MessageTemplatesRepositoryImpl implements MessageTemplatesRepository {
  MessageTemplatesRepositoryImpl(this._remote);
  final MessageTemplatesRemoteDataSource _remote;

  @override
  Future<Result<List<MessageTemplateSummary>>> getTemplates() =>
      guard(() => _remote.getTemplates());
}
