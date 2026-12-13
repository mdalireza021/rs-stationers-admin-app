import '../../../../core/api/paged.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result.dart';
import '../entities/push.dart';
import '../repositories/push_repository.dart';

class GetPushSettingsUseCase implements UseCase<PushSettings, NoParams> {
  GetPushSettingsUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<PushSettings>> call(NoParams params) => _repo.getSettings();
}

class SavePushSettingsUseCase implements UseCase<PushSettings, PushSettings> {
  SavePushSettingsUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<PushSettings>> call(PushSettings s) => _repo.saveSettings(s);
}

class GetPushItemTypesUseCase implements UseCase<List<PushItemType>, NoParams> {
  GetPushItemTypesUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<List<PushItemType>>> call(NoParams params) =>
      _repo.getItemTypes();
}

class GetPushEventTemplatesUseCase
    implements UseCase<List<PushEventTemplate>, NoParams> {
  GetPushEventTemplatesUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<List<PushEventTemplate>>> call(NoParams params) =>
      _repo.getEventTemplates();
}

class SavePushEventTemplateParams {
  const SavePushEventTemplateParams(this.event, this.input);
  final String event;
  final PushEventTemplateInput input;
}

class SavePushEventTemplateUseCase
    implements UseCase<PushEventTemplate, SavePushEventTemplateParams> {
  SavePushEventTemplateUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<PushEventTemplate>> call(SavePushEventTemplateParams p) =>
      _repo.saveEventTemplate(p.event, p.input);
}

class ResetPushEventTemplateUseCase
    implements UseCase<PushEventTemplate, String> {
  ResetPushEventTemplateUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<PushEventTemplate>> call(String event) =>
      _repo.resetEventTemplate(event);
}

class GetPushTemplatesUseCase implements UseCase<List<PushTemplate>, NoParams> {
  GetPushTemplatesUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<List<PushTemplate>>> call(NoParams params) =>
      _repo.getTemplates();
}

class GetPushTemplateUseCase implements UseCase<PushTemplate, int> {
  GetPushTemplateUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<PushTemplate>> call(int id) => _repo.getTemplate(id);
}

class SavePushTemplateParams {
  const SavePushTemplateParams(this.input, {this.id});

  /// Null creates a new template.
  final int? id;
  final PushTemplateInput input;
}

class SavePushTemplateUseCase
    implements UseCase<PushTemplate, SavePushTemplateParams> {
  SavePushTemplateUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<PushTemplate>> call(SavePushTemplateParams p) =>
      _repo.saveTemplate(p.id, p.input);
}

class DeletePushTemplateUseCase implements UseCase<void, int> {
  DeletePushTemplateUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<void>> call(int id) => _repo.deleteTemplate(id);
}

class GetPushAudienceUseCase implements UseCase<int, PushSendInput> {
  GetPushAudienceUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<int>> call(PushSendInput input) => _repo.audience(input);
}

class SendPushParams {
  const SendPushParams(this.input, this.idempotencyKey);
  final PushSendInput input;

  /// The same key for every retry of one tap of Send.
  final String idempotencyKey;
}

class SendPushUseCase implements UseCase<PushNotification, SendPushParams> {
  SendPushUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<PushNotification>> call(SendPushParams p) =>
      _repo.send(p.input, p.idempotencyKey);
}

class ContinuePushUseCase implements UseCase<PushNotification, int> {
  ContinuePushUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<PushNotification>> call(int id) => _repo.continueSend(id);
}

class GetPushHistoryUseCase
    implements UseCase<Paged<PushNotification>, ListParams> {
  GetPushHistoryUseCase(this._repo);
  final PushRepository _repo;

  @override
  Future<Result<Paged<PushNotification>>> call(ListParams params) =>
      _repo.history(params);
}

/// How [drivePushSend] ended.
class PushDriveResult {
  const PushDriveResult(this.push, {this.failure, this.stopped = false});

  /// The latest state the server returned.
  final PushNotification push;

  /// Why the loop gave up, when it did.
  final Failure? failure;

  /// The user stopped it; the send stays `sending` and can be continued.
  final bool stopped;
}

/// Calls continue while [start] is still `sending`, reporting each batch to
/// [onProgress].
///
/// A 409 means another request has the batch: waits 1, 2, then 4 seconds
/// before asking again (a finished send just returns itself), then gives up
/// so the admin can continue from the history.
Future<PushDriveResult> drivePushSend({
  required PushNotification start,
  required Future<Result<PushNotification>> Function(int id) next,
  void Function(PushNotification push)? onProgress,
  bool Function()? stopped,
  Future<void> Function(Duration delay)? wait,
  int maxConflicts = 3,
}) async {
  final pause = wait ?? Future<void>.delayed;
  var current = start;
  var conflicts = 0;
  while (current.isSending) {
    if (stopped?.call() ?? false) {
      return PushDriveResult(current, stopped: true);
    }
    final r = await next(current.pushNotificationId);
    switch (r) {
      case Ok(:final value):
        current = value;
        conflicts = 0;
        onProgress?.call(value);
      case Err(failure: final ConflictFailure f):
        if (conflicts >= maxConflicts) {
          return PushDriveResult(current, failure: f);
        }
        await pause(Duration(seconds: 1 << conflicts));
        conflicts++;
      case Err(:final failure):
        return PushDriveResult(current, failure: failure);
    }
  }
  return PushDriveResult(current);
}
