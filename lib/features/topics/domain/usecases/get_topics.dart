import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/topic_summary.dart';
import '../repositories/topics_repository.dart';

class GetTopicsUseCase implements UseCase<Paged<TopicSummary>, ListParams> {
  GetTopicsUseCase(this._repo);
  final TopicsRepository _repo;

  @override
  Future<Result<Paged<TopicSummary>>> call(ListParams params) =>
      _repo.getTopics(params);
}
