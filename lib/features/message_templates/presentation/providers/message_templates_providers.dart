import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/message_templates_remote_data_source.dart';
import '../../data/repositories/message_templates_repository_impl.dart';
import '../../domain/entities/message_template_summary.dart';
import '../../domain/repositories/message_templates_repository.dart';
import '../../domain/usecases/get_templates.dart';

final messageTemplatesRepositoryProvider = Provider<MessageTemplatesRepository>(
  (ref) => MessageTemplatesRepositoryImpl(
    MessageTemplatesRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getTemplatesUseCaseProvider = Provider(
  (ref) => GetTemplatesUseCase(ref.watch(messageTemplatesRepositoryProvider)),
);

final messageTemplatesListProvider =
    FutureProvider.autoDispose<List<MessageTemplateSummary>>(
      (ref) async =>
          (await ref.watch(getTemplatesUseCaseProvider)(const NoParams()))
              .getOrThrow(),
    );
