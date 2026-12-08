import '../../../../core/result.dart';
import '../entities/message_template_summary.dart';
import '../repositories/message_templates_repository.dart';

class GetTemplatesUseCase
    implements UseCase<List<MessageTemplateSummary>, NoParams> {
  GetTemplatesUseCase(this._repo);
  final MessageTemplatesRepository _repo;

  @override
  Future<Result<List<MessageTemplateSummary>>> call(NoParams params) =>
      _repo.getTemplates();
}
