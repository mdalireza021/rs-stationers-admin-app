import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/message_queue_remote_data_source.dart';
import '../../data/repositories/message_queue_repository_impl.dart';
import '../../domain/entities/queued_email.dart';
import '../../domain/repositories/message_queue_repository.dart';
import '../../domain/usecases/get_emails.dart';

final messageQueueRepositoryProvider = Provider<MessageQueueRepository>(
  (ref) => MessageQueueRepositoryImpl(
    MessageQueueRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getEmailsUseCaseProvider = Provider(
  (ref) => GetEmailsUseCase(ref.watch(messageQueueRepositoryProvider)),
);

class MessageQueueController extends PagedController<QueuedEmail> {
  @override
  Future<Paged<QueuedEmail>> fetch(ListParams params) async =>
      (await ref.read(getEmailsUseCaseProvider)(params)).getOrThrow();
}

final messageQueueControllerProvider =
    AsyncNotifierProvider<MessageQueueController, PagedState<QueuedEmail>>(
      MessageQueueController.new,
    );
