import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/push.dart';
import '../models/push_models.dart';

class PushRemoteDataSource {
  PushRemoteDataSource(this._dio);
  final Dio _dio;

  Map<String, dynamic> _map(Response<dynamic> res) =>
      unwrap(res) as Map<String, dynamic>;

  List<Map<String, dynamic>> _list(Response<dynamic> res) =>
      (unwrap(res) as List).cast<Map<String, dynamic>>();

  Future<PushSettings> getSettings() async =>
      pushSettingsFromJson(_map(await _dio.get(Endpoints.pushSettings)));

  Future<PushSettings> saveSettings(PushSettings s) async =>
      pushSettingsFromJson(
        _map(
          await _dio.put(Endpoints.pushSettings, data: pushSettingsToJson(s)),
        ),
      );

  Future<List<PushItemType>> getItemTypes() async =>
      _list(await _dio.get(Endpoints.pushItemTypes))
          .map(pushItemTypeFromJson)
          .toList();

  Future<List<PushEventTemplate>> getEventTemplates() async =>
      _list(await _dio.get(Endpoints.pushEventTemplates))
          .map(pushEventTemplateFromJson)
          .toList();

  Future<PushEventTemplate> saveEventTemplate(
    String event,
    PushEventTemplateInput input,
  ) async => pushEventTemplateFromJson(
    _map(
      await _dio.put(
        Endpoints.pushEventTemplate(event),
        data: pushEventTemplateInputToJson(input),
      ),
    ),
  );

  Future<PushEventTemplate> resetEventTemplate(String event) async =>
      pushEventTemplateFromJson(
        _map(await _dio.delete(Endpoints.pushEventTemplate(event))),
      );

  Future<List<PushTemplate>> getTemplates() async =>
      _list(await _dio.get(Endpoints.pushTemplates))
          .map(pushTemplateFromJson)
          .toList();

  Future<PushTemplate> getTemplate(int id) async =>
      pushTemplateFromJson(_map(await _dio.get(Endpoints.pushTemplate(id))));

  Future<PushTemplate> saveTemplate(int? id, PushTemplateInput input) async {
    final body = pushTemplateInputToJson(input);
    final res = id == null
        ? await _dio.post(Endpoints.pushTemplates, data: body)
        : await _dio.put(Endpoints.pushTemplate(id), data: body);
    return pushTemplateFromJson(_map(res));
  }

  Future<void> deleteTemplate(int id) async =>
      unwrap(await _dio.delete(Endpoints.pushTemplate(id)));

  /// How many Android devices [input]'s target would reach.
  Future<int> audience(PushSendInput input) async {
    final data = _map(
      await _dio.get(
        Endpoints.pushAudience,
        queryParameters: pushAudienceQuery(input),
      ),
    );
    return (data['devices'] as num?)?.toInt() ?? 0;
  }

  /// [idempotencyKey] makes a repeated request return the first send instead
  /// of sending again.
  Future<PushNotification> send(
    PushSendInput input,
    String idempotencyKey,
  ) async => pushNotificationFromJson(
    _map(
      await _dio.post(
        Endpoints.pushSend,
        data: pushSendInputToJson(input),
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
    ),
  );

  Future<PushNotification> continueSend(int id) async =>
      pushNotificationFromJson(
        _map(await _dio.post(Endpoints.pushContinue(id))),
      );

  Future<Paged<PushNotification>> history(ListParams params) async =>
      Paged.fromJson(
        _map(
          await _dio.get(
            Endpoints.pushHistory,
            queryParameters: params.toQuery(),
          ),
        ),
        pushNotificationFromJson,
      );
}
