import 'slider_detail.dart';

/// A row of the slides list. The list returns every field, so it also holds
/// the whole slide.
class SliderSummary {
  const SliderSummary({
    required this.sliderId,
    required this.pictureUrl,
    required this.title,
    required this.linkType,
    required this.displayOrder,
    required this.published,
    required this.startDate,
    required this.endDate,
    this.mobilePictureUrl,
    this.entityId,
    this.url,
    this.updatedAt,
  });

  final int sliderId;
  final String pictureUrl;
  final String? title;
  final String linkType;
  final int displayOrder;
  final bool published;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? mobilePictureUrl;
  final int? entityId;
  final String? url;
  final DateTime? updatedAt;

  SliderLinkType get link => SliderLinkType.fromApi(linkType);

  SlideStatus statusAt(DateTime now) => slideStatus(
    published: published,
    startDate: startDate,
    endDate: endDate,
    now: now,
  );

  SliderInput get input => SliderInput(
    pictureUrl: pictureUrl,
    mobilePictureUrl: mobilePictureUrl,
    title: title,
    linkType: link,
    entityId: entityId,
    url: url,
    displayOrder: displayOrder,
    published: published,
    startDate: startDate,
    endDate: endDate,
  );
}
