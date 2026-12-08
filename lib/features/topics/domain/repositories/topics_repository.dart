import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/topic_summary.dart';

abstract class TopicsRepository {
  Future<Result<Paged<TopicSummary>>> getTopics(ListParams params);
}
