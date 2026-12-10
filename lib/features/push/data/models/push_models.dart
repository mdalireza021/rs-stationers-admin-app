import '../../../../core/format.dart';
import '../../domain/entities/push.dart';

int _int(dynamic v, [int fallback = 0]) => (v as num?)?.toInt() ?? fallback;
int? _intOrNull(dynamic v) => (v as num?)?.toInt();
String? _str(dynamic v) => v?.toString();

PushSettings pushSettingsFromJson(Map<String, dynamic> j) =>
    PushSettings(pushEnabled: j['pushEnabled'] as bool? ?? false);

Map<String, dynamic> pushSettingsToJson(PushSettings s) => {
  'pushEnabled': s.pushEnabled,
};

PushItemType pushItemTypeFromJson(Map<String, dynamic> j) => PushItemType(
  _int(j['value']),
  j['label'] as String? ?? 'Type ${j['value']}',
  needsItemId: j['needsItemId'] as bool? ?? false,
);

PushEventTemplate pushEventTemplateFromJson(Map<String, dynamic> j) =>
    PushEventTemplate(
      event: j['event'] as String,
      title: j['title'] as String? ?? '',
      body: j['body'] as String? ?? '',
      enabled: j['enabled'] as bool? ?? true,
      customized: j['customized'] as bool? ?? false,
      itemType: _int(j['itemType'], PushItemType.order),
    );

Map<String, dynamic> pushEventTemplateInputToJson(PushEventTemplateInput i) => {
  'title': i.title,
  'body': i.body,
  'enabled': i.enabled,
};

/// Sends `itemId` only for a type that takes one, so an id left over from
/// another type is dropped.
Map<String, dynamic> _item(int itemType, int? itemId) {
  final needs = PushItemType.of(itemType).needsItemId;
  return {'itemType': itemType, if (needs && itemId != null) 'itemId': itemId};
}

PushTemplate pushTemplateFromJson(Map<String, dynamic> j) => PushTemplate(
  templateId: _int(j['templateId']),
  updatedAt: parseDate(j['updatedAt']),
  input: PushTemplateInput(
    name: j['name'] as String? ?? '',
    title: j['title'] as String? ?? '',
    body: j['body'] as String? ?? '',
    imageUrl: j['imageUrl'] as String?,
    itemType: _int(j['itemType']),
    itemId: _intOrNull(j['itemId']),
  ),
);

Map<String, dynamic> pushTemplateInputToJson(PushTemplateInput i) => {
  'name': i.name,
  'title': i.title,
  'body': i.body,
  'imageUrl': i.imageUrl,
  ..._item(i.itemType, i.itemId),
};

/// The query of `GET /admin/push/audience`.
Map<String, dynamic> pushAudienceQuery(PushSendInput i) => {
  'target': i.target.api,
  if (i.target == PushTarget.customer) 'customerId': i.customerId,
  if (i.target == PushTarget.subscription) 'subscriptionId': i.subscriptionId,
};

Map<String, dynamic> pushSendInputToJson(PushSendInput i) => {
  ...pushAudienceQuery(i),
  'title': i.title,
  'body': i.body,
  if (i.imageUrl != null) 'imageUrl': i.imageUrl,
  ..._item(i.itemType, i.itemId),
};

PushNotification pushNotificationFromJson(Map<String, dynamic> j) =>
    PushNotification(
      pushNotificationId: _int(j['pushNotificationId']),
      kind: j['kind'] as String? ?? 'campaign',
      target: j['target'] as String? ?? '',
      targetValue: _str(j['targetValue']),
      event: j['event'] as String?,
      title: j['title'] as String?,
      body: j['body'] as String?,
      imageUrl: j['imageUrl'] as String?,
      itemType: _int(j['itemType']),
      itemId: _intOrNull(j['itemId']),
      status: j['status'] as String? ?? '',
      sentCount: _int(j['sentCount']),
      failedCount: _int(j['failedCount']),
      totalAudience: _int(j['totalAudience']),
      remaining: _int(j['remaining']),
      error: j['error'] as String?,
      createdByCustomerId: _intOrNull(j['createdByCustomerId']),
      createdAt: parseDate(j['createdAt']),
    );
