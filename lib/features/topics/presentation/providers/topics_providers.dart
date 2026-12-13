import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/topics_remote_data_source.dart';
import '../../data/repositories/topics_repository_impl.dart';
import '../../domain/entities/topic_summary.dart';
import '../../domain/repositories/topics_repository.dart';
import '../../domain/usecases/get_topics.dart';

final topicsRepositoryProvider = Provider<TopicsRepository>(
  (ref) => TopicsRepositoryImpl(TopicsRemoteDataSource(ref.watch(dioProvider))),
);

final getTopicsUseCaseProvider = Provider(
  (ref) => GetTopicsUseCase(ref.watch(topicsRepositoryProvider)),
);

class TopicsController extends PagedController<TopicSummary> {
  @override
  Future<Paged<TopicSummary>> fetch(ListParams params) async =>
      (await ref.read(getTopicsUseCaseProvider)(params)).getOrThrow();
}

final topicsControllerProvider =
    AsyncNotifierProvider<TopicsController, PagedState<TopicSummary>>(
      TopicsController.new,
    );
