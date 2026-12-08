/// What a slide opens when tapped.
enum SliderLinkType {
  none('None', 'None'),
  product('Product', 'Product'),
  category('Category', 'Category'),
  manufacturer('Manufacturer', 'Brand'),
  topic('Topic', 'Topic'),
  url('Url', 'URL');

  const SliderLinkType(this.api, this.label);

  /// The value the API uses.
  final String api;
  final String label;

  /// Product, category, brand and topic links need an `entityId`.
  bool get needsEntity =>
      this == product ||
      this == category ||
      this == manufacturer ||
      this == topic;
  bool get needsUrl => this == url;

  static SliderLinkType fromApi(String? v) => SliderLinkType.values.firstWhere(
    (t) => t.api == v,
    orElse: () => SliderLinkType.none,
  );
}

/// Where a slide stands right now.
enum SlideStatus { live, scheduled, expired, hidden }

SlideStatus slideStatus({
  required bool published,
  DateTime? startDate,
  DateTime? endDate,
  required DateTime now,
}) {
  if (!published) return SlideStatus.hidden;
  if (startDate != null && now.isBefore(startDate)) {
    return SlideStatus.scheduled;
  }
  if (endDate != null && !now.isBefore(endDate)) return SlideStatus.expired;
  return SlideStatus.live;
}

/// What the form edits, and what create/replace send.
class SliderInput {
  const SliderInput({
    required this.pictureUrl,
    this.mobilePictureUrl,
    this.title,
    this.linkType = SliderLinkType.none,
    this.entityId,
    this.url,
    this.displayOrder = 0,
    this.published = true,
    this.startDate,
    this.endDate,
  });

  final String pictureUrl;
  final String? mobilePictureUrl;
  final String? title;
  final SliderLinkType linkType;
  final int? entityId;
  final String? url;
  final int displayOrder;
  final bool published;

  /// UTC instants; null means no limit.
  final DateTime? startDate;
  final DateTime? endDate;

  SliderInput copyWith({int? displayOrder}) => SliderInput(
    pictureUrl: pictureUrl,
    mobilePictureUrl: mobilePictureUrl,
    title: title,
    linkType: linkType,
    entityId: entityId,
    url: url,
    displayOrder: displayOrder ?? this.displayOrder,
    published: published,
    startDate: startDate,
    endDate: endDate,
  );
}

class SliderDetail {
  const SliderDetail({
    required this.sliderId,
    required this.input,
    this.updatedAt,
  });
  final int sliderId;
  final SliderInput input;
  final DateTime? updatedAt;
}
