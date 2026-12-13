import '../../../../core/api/guard.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../domain/entities/push.dart';
import '../../domain/repositories/push_repository.dart';
import '../datasources/push_remote_data_source.dart';

class PushRepositoryImpl implements PushRepository {
  PushRepositoryImpl(this._remote);
  final PushRemoteDataSource _remote;

  @override
  Future<Result<PushSettings>> getSettings() =>
      guard(() => _remote.getSettings());

  @override
  Future<Result<PushSettings>> saveSettings(PushSettings settings) =>
      guard(() => _remote.saveSettings(settings));

  @override
  Future<Result<List<PushItemType>>> getItemTypes() =>
      guard(() => _remote.getItemTypes());

  @override
  Future<Result<List<PushEventTemplate>>> getEventTemplates() =>
      guard(() => _remote.getEventTemplates());

  @override
  Future<Result<PushEventTemplate>> saveEventTemplate(
    String event,
    PushEventTemplateInput input,
  ) => guard(() => _remote.saveEventTemplate(event, input));

  @override
  Future<Result<PushEventTemplate>> resetEventTemplate(String event) =>
      guard(() => _remote.resetEventTemplate(event));

  @override
  Future<Result<List<PushTemplate>>> getTemplates() =>
      guard(() => _remote.getTemplates());

  @override
  Future<Result<PushTemplate>> getTemplate(int id) =>
      guard(() => _remote.getTemplate(id));

  @override
  Future<Result<PushTemplate>> saveTemplate(int? id, PushTemplateInput input) =>
      guard(() => _remote.saveTemplate(id, input));

  @override
  Future<Result<void>> deleteTemplate(int id) =>
      guard(() => _remote.deleteTemplate(id));

  @override
  Future<Result<int>> audience(PushSendInput input) =>
      guard(() => _remote.audience(input));

  @override
  Future<Result<PushNotification>> send(
    PushSendInput input,
    String idempotencyKey,
  ) => guard(() => _remote.send(input, idempotencyKey));

  @override
  Future<Result<PushNotification>> continueSend(int pushNotificationId) =>
      guard(() => _remote.continueSend(pushNotificationId));

  @override
  Future<Result<Paged<PushNotification>>> history(ListParams params) =>
      guard(() => _remote.history(params));
}
