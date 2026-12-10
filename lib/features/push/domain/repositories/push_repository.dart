import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../entities/push.dart';

abstract class PushRepository {
  Future<Result<PushSettings>> getSettings();

  /// Replaces the group and returns what the server saved.
  Future<Result<PushSettings>> saveSettings(PushSettings settings);

  Future<Result<List<PushItemType>>> getItemTypes();

  Future<Result<List<PushEventTemplate>>> getEventTemplates();
  Future<Result<PushEventTemplate>> saveEventTemplate(
    String event,
    PushEventTemplateInput input,
  );

  /// Back to the default wording, switched on.
  Future<Result<PushEventTemplate>> resetEventTemplate(String event);

  Future<Result<List<PushTemplate>>> getTemplates();
  Future<Result<PushTemplate>> getTemplate(int id);

  /// Creates the template when [id] is null, else replaces it.
  Future<Result<PushTemplate>> saveTemplate(int? id, PushTemplateInput input);
  Future<Result<void>> deleteTemplate(int id);

  /// How many devices the target of [input] would reach.
  Future<Result<int>> audience(PushSendInput input);
  Future<Result<PushNotification>> send(
    PushSendInput input,
    String idempotencyKey,
  );

  /// Sends the next batch of a send that is still `sending`.
  Future<Result<PushNotification>> continueSend(int pushNotificationId);
  Future<Result<Paged<PushNotification>>> history(ListParams params);
}
