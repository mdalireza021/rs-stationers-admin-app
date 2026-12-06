import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/topic_summary.dart';
import '../../domain/repositories/topics_repository.dart';
import '../datasources/topics_remote_data_source.dart';

class TopicsRepositoryImpl implements TopicsRepository {
  TopicsRepositoryImpl(this._remote);
  final TopicsRemoteDataSource _remote;

  @override
  Future<Result<Paged<TopicSummary>>> getTopics(ListParams params) =>
      guard(() => _remote.getTopics(params));
}
