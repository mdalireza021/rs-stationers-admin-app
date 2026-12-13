import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/paged_list.dart';
import '../../data/datasources/push_remote_data_source.dart';
import '../../data/repositories/push_repository_impl.dart';
import '../../domain/entities/push.dart';
import '../../domain/repositories/push_repository.dart';
import '../../domain/usecases/push_use_cases.dart';

final pushRepositoryProvider = Provider<PushRepository>(
  (ref) => PushRepositoryImpl(PushRemoteDataSource(ref.watch(dioProvider))),
);

PushRepository _repo(Ref ref) => ref.watch(pushRepositoryProvider);

final getPushSettingsUseCaseProvider = Provider(
  (ref) => GetPushSettingsUseCase(_repo(ref)),
);
final savePushSettingsUseCaseProvider = Provider(
  (ref) => SavePushSettingsUseCase(_repo(ref)),
);
final getPushItemTypesUseCaseProvider = Provider(
  (ref) => GetPushItemTypesUseCase(_repo(ref)),
);
final getPushEventTemplatesUseCaseProvider = Provider(
  (ref) => GetPushEventTemplatesUseCase(_repo(ref)),
);
final savePushEventTemplateUseCaseProvider = Provider(
  (ref) => SavePushEventTemplateUseCase(_repo(ref)),
);
final resetPushEventTemplateUseCaseProvider = Provider(
  (ref) => ResetPushEventTemplateUseCase(_repo(ref)),
);
final getPushTemplatesUseCaseProvider = Provider(
  (ref) => GetPushTemplatesUseCase(_repo(ref)),
);
final getPushTemplateUseCaseProvider = Provider(
  (ref) => GetPushTemplateUseCase(_repo(ref)),
);
final savePushTemplateUseCaseProvider = Provider(
  (ref) => SavePushTemplateUseCase(_repo(ref)),
);
final deletePushTemplateUseCaseProvider = Provider(
  (ref) => DeletePushTemplateUseCase(_repo(ref)),
);
final getPushAudienceUseCaseProvider = Provider(
  (ref) => GetPushAudienceUseCase(_repo(ref)),
);
final sendPushUseCaseProvider = Provider((ref) => SendPushUseCase(_repo(ref)));
final continuePushUseCaseProvider = Provider(
  (ref) => ContinuePushUseCase(_repo(ref)),
);
final getPushHistoryUseCaseProvider = Provider(
  (ref) => GetPushHistoryUseCase(_repo(ref)),
);

/// The settings group, for the settings screen (needs `ManageSettings`).
final pushSettingsProvider = FutureProvider.autoDispose<PushSettings>(
  (ref) async =>
      (await ref.watch(getPushSettingsUseCaseProvider)(const NoParams()))
          .getOrThrow(),
);

/// Whether push is on, for the push screens: null when this account cannot
/// read the settings (no `ManageSettings`) or they failed to load. Then the
/// Send button stays on and the server's 409 has the last word.
final pushEnabledProvider = FutureProvider.autoDispose<bool?>((ref) async {
  final r = await ref.watch(getPushSettingsUseCaseProvider)(const NoParams());
  return switch (r) {
    Ok(:final value) => value.pushEnabled,
    Err() => null,
  };
});

/// The item type dropdown. Falls back to the table of the API doc.
final pushItemTypesProvider = FutureProvider<List<PushItemType>>((ref) async {
  final r = await ref.watch(getPushItemTypesUseCaseProvider)(const NoParams());
  return switch (r) {
    Ok(:final value) when value.isNotEmpty => value,
    _ => PushItemType.defaults,
  };
});

final pushEventTemplatesProvider =
    FutureProvider.autoDispose<List<PushEventTemplate>>(
      (ref) async => (await ref.watch(getPushEventTemplatesUseCaseProvider)(
        const NoParams(),
      )).getOrThrow(),
    );

/// One order event. There is no single-event GET, so it comes from the list.
final pushEventTemplateProvider = FutureProvider.autoDispose
    .family<PushEventTemplate, String>((ref, event) async {
      final all = await ref.watch(pushEventTemplatesProvider.future);
      final hit = all.where((e) => e.event == event).firstOrNull;
      if (hit == null) throw const NotFoundFailure('Unknown order event.');
      return hit;
    });

final pushTemplatesProvider = FutureProvider.autoDispose<List<PushTemplate>>(
  (ref) async =>
      (await ref.watch(getPushTemplatesUseCaseProvider)(const NoParams()))
          .getOrThrow(),
);

final pushTemplateDetailProvider = FutureProvider.autoDispose
    .family<PushTemplate, int>(
      (ref, id) async =>
          (await ref.watch(getPushTemplateUseCaseProvider)(id)).getOrThrow(),
    );

class PushHistoryController extends PagedController<PushNotification> {
  @override
  Future<Paged<PushNotification>> fetch(ListParams params) async =>
      (await ref.read(getPushHistoryUseCaseProvider)(params)).getOrThrow();
}

final pushHistoryControllerProvider =
    AsyncNotifierProvider<PushHistoryController, PagedState<PushNotification>>(
      PushHistoryController.new,
    );
