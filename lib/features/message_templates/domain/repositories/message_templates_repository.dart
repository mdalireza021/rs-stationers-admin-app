import '../../../../core/result.dart';
import '../entities/message_template_summary.dart';

abstract class MessageTemplatesRepository {
  Future<Result<List<MessageTemplateSummary>>> getTemplates();
}
