/// The `pushEnabled` settings group. Off (the default) sends nothing at all.
class PushSettings {
  const PushSettings({required this.pushEnabled});
  final bool pushEnabled;
}

/// What a push opens in the storefront app (`itemType`).
class PushItemType {
  const PushItemType(this.value, this.label, {required this.needsItemId});
  final int value;
  final String label;

  /// Product, category, brand and order need an `itemId`; the others must
  /// leave it empty.
  final bool needsItemId;

  static const none = 0;
  static const product = 10;
  static const category = 20;
  static const manufacturer = 30;
  static const order = 40;
  static const account = 50;

  /// The table of the API doc, used until `GET /admin/push/item-types`
  /// answers (and when it cannot).
  static const defaults = [
    PushItemType(none, 'None', needsItemId: false),
    PushItemType(product, 'Product', needsItemId: true),
    PushItemType(category, 'Category', needsItemId: true),
    PushItemType(manufacturer, 'Manufacturer', needsItemId: true),
    PushItemType(order, 'Order', needsItemId: true),
    PushItemType(account, 'Account', needsItemId: false),
  ];

  static PushItemType of(int value, [List<PushItemType> types = defaults]) =>
      types.where((t) => t.value == value).firstOrNull ??
      defaults.where((t) => t.value == value).firstOrNull ??
      PushItemType(value, 'Type $value', needsItemId: false);
}

/// The placeholders order pushes fill in per order.
const orderPushPlaceholders = ['orderNumber', 'customerName', 'total'];

final _braces = RegExp(r'\{\{([^{}]*)\}\}');

/// Every `{{...}}` in [text] whose name is not one of [allowed], as written.
/// Those are sent to the phone as they are.
List<String> unknownPlaceholders(
  String text, [
  List<String> allowed = const [],
]) => [
  for (final m in _braces.allMatches(text))
    if (!allowed.contains(m.group(1))) m.group(0)!,
];

/// One of the seven order events and the wording its push uses.
class PushEventTemplate {
  const PushEventTemplate({
    required this.event,
    required this.title,
    required this.body,
    required this.enabled,
    required this.customized,
    this.itemType = PushItemType.order,
  });

  /// `placed`, `confirmed`, `processing`, `shipped`, `delivered`,
  /// `cancelled` or `returned`.
  final String event;
  final String title;
  final String body;
  final bool enabled;

  /// False while the built-in default is used: only then is there nothing
  /// to reset.
  final bool customized;

  /// Always 40 (Order): an order push opens the order.
  final int itemType;

  /// "Sent when" of the API doc, for the list.
  String get description => switch (event) {
    'placed' => 'The customer places the order',
    'confirmed' => 'An admin confirms it',
    'processing' => 'An admin sets it to processing',
    'shipped' => 'An admin ships it',
    'delivered' => 'It is delivered',
    'cancelled' => 'It is cancelled (by admin or customer)',
    'returned' => 'A delivery is returned',
    _ => 'Order event "$event"',
  };

  /// The event name with a capital, for titles.
  String get label =>
      event.isEmpty ? event : '${event[0].toUpperCase()}${event.substring(1)}';
}

/// What the order push form sends.
class PushEventTemplateInput {
  const PushEventTemplateInput({
    required this.title,
    required this.body,
    required this.enabled,
  });
  final String title;
  final String body;
  final bool enabled;
}

/// What a campaign template form edits. [itemId] is kept only when the type
/// needs one.
class PushTemplateInput {
  const PushTemplateInput({
    required this.name,
    required this.title,
    required this.body,
    this.imageUrl,
    this.itemType = PushItemType.none,
    this.itemId,
  });
  final String name;
  final String title;
  final String body;
  final String? imageUrl;
  final int itemType;
  final int? itemId;
}

class PushTemplate {
  const PushTemplate({
    required this.templateId,
    required this.input,
    this.updatedAt,
  });
  final int templateId;
  final PushTemplateInput input;
  final DateTime? updatedAt;
}

/// Who a campaign goes to.
enum PushTarget {
  all('all', 'All devices'),
  customer('customer', 'One customer'),
  subscription('subscription', 'One device');

  const PushTarget(this.api, this.label);
  final String api;
  final String label;
}

/// The body of `POST /admin/push/send`.
///
/// The app always sends the whole message (no `templateId`): a template only
/// prefills the form, so what the admin sees is exactly what goes out.
class PushSendInput {
  const PushSendInput({
    required this.target,
    this.customerId,
    this.subscriptionId,
    required this.title,
    required this.body,
    this.imageUrl,
    this.itemType = PushItemType.none,
    this.itemId,
  });
  final PushTarget target;
  final int? customerId;
  final String? subscriptionId;
  final String title;
  final String body;
  final String? imageUrl;
  final int itemType;
  final int? itemId;
}

/// One send, campaign or order, as `POST /admin/push/send`, `continue` and
/// the history return it.
class PushNotification {
  const PushNotification({
    required this.pushNotificationId,
    required this.kind,
    required this.target,
    required this.status,
    this.targetValue,
    this.event,
    this.title,
    this.body,
    this.imageUrl,
    this.itemType = PushItemType.none,
    this.itemId,
    this.sentCount = 0,
    this.failedCount = 0,
    this.totalAudience = 0,
    this.remaining = 0,
    this.error,
    this.createdByCustomerId,
    this.createdAt,
  });

  final int pushNotificationId;

  /// `campaign` or `order`.
  final String kind;

  /// `all`, `customer`, `subscription`, or `order` for an order push.
  final String target;

  /// The customer id, or the first 8 characters of a device token.
  final String? targetValue;

  /// The order event, for an order push.
  final String? event;
  final String? title;
  final String? body;
  final String? imageUrl;
  final int itemType;
  final int? itemId;

  /// `sending`, `sent`, `partial`, `failed` or `skipped`.
  final String status;
  final int sentCount;
  final int failedCount;
  final int totalAudience;
  final int remaining;

  /// The first reason a device failed, or why nothing was sent.
  final String? error;
  final int? createdByCustomerId;
  final DateTime? createdAt;

  /// Devices are left: call continue.
  bool get isSending => status == 'sending';

  int get processed => sentCount + failedCount;

  String get statusLabel => pushStatusLabel(status);

  /// Who it went to, in words.
  String get targetLabel => switch (target) {
    'all' => 'All devices',
    'customer' => 'Customer #${targetValue ?? '?'}',
    'subscription' => 'Device ${targetValue ?? ''}…',
    'order' => 'Customer #${targetValue ?? '?'}',
    _ => targetValue == null ? target : '$target $targetValue',
  };
}

String pushStatusLabel(String status) => switch (status) {
  'sending' => 'Sending',
  'sent' => 'Sent',
  'partial' => 'Partly sent',
  'failed' => 'Failed',
  'skipped' => 'Skipped',
  _ => status,
};

/// A plain explanation of an `error` code.
String pushErrorLabel(String code) => switch (code) {
  'PUSH_UNAVAILABLE' => 'No Firebase service account is stored, or it cannot be read. Upload the key in Mobile devices → Push credentials.',
  'UNREGISTERED' =>
    'A phone no longer has the app. The server removed that device.',
  'NETWORK_ERROR' => 'The request to Google failed or timed out.',
  'NO_DEVICES' => 'There was nobody to send to.',
  _ => "Google's error: $code",
};
