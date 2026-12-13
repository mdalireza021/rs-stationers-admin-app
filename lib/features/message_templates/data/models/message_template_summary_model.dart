import '../../../../core/format.dart';
import '../../domain/entities/message_template_summary.dart';

class MessageTemplateSummaryModel extends MessageTemplateSummary {
  const MessageTemplateSummaryModel({
    required super.name,
    required super.description,
    required super.customized,
    required super.isActive,
    required super.subject,
    required super.updatedAt,
  });

  factory MessageTemplateSummaryModel.fromJson(Map<String, dynamic> j) =>
      MessageTemplateSummaryModel(
        name: j['name'] as String,
        description: j['description'] as String,
        customized: j['customized'] as bool? ?? false,
        isActive: j['isActive'] as bool? ?? false,
        subject: j['subject'] as String?,
        updatedAt: parseDate(j['updatedAt']),
      );
}
