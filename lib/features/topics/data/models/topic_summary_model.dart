import '../../../../core/format.dart';
import '../../domain/entities/topic_summary.dart';

class TopicSummaryModel extends TopicSummary {
  const TopicSummaryModel({
    required super.topicId,
    required super.systemName,
    required super.title,
    required super.seName,
    required super.published,
    required super.includeInFooter,
    required super.includeInTopMenu,
    required super.displayOrder,
    required super.system,
    required super.updatedAt,
  });

  factory TopicSummaryModel.fromJson(Map<String, dynamic> j) =>
      TopicSummaryModel(
        topicId: (j['topicId'] as num).toInt(),
        systemName: j['systemName'] as String,
        title: j['title'] as String,
        seName: j['seName'] as String,
        published: j['published'] as bool? ?? false,
        includeInFooter: j['includeInFooter'] as bool? ?? false,
        includeInTopMenu: j['includeInTopMenu'] as bool? ?? false,
        displayOrder: (j['displayOrder'] as num).toInt(),
        system: j['system'] as bool? ?? false,
        updatedAt: parseDate(j['updatedAt']),
      );
}
