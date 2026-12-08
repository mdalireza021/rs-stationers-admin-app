import '../../../../core/format.dart';
import '../../domain/entities/slider_detail.dart';

SliderDetail sliderDetailFromJson(Map<String, dynamic> j) => SliderDetail(
  sliderId: (j['sliderId'] as num).toInt(),
  updatedAt: parseDate(j['updatedAt']),
  input: SliderInput(
    pictureUrl: j['pictureUrl'] as String,
    mobilePictureUrl: j['mobilePictureUrl'] as String?,
    title: j['title'] as String?,
    linkType: SliderLinkType.fromApi(j['linkType'] as String?),
    entityId: (j['entityId'] as num?)?.toInt(),
    url: j['url'] as String?,
    displayOrder: (j['displayOrder'] as num?)?.toInt() ?? 0,
    published: j['published'] as bool? ?? true,
    startDate: parseDate(j['startDate']),
    endDate: parseDate(j['endDate']),
  ),
);

/// The request body. Sends `entityId` only for links that take one and `url`
/// only for a Url link, so a value left over from another type is dropped.
Map<String, dynamic> sliderInputToJson(SliderInput s) => {
  'pictureUrl': s.pictureUrl,
  'mobilePictureUrl': s.mobilePictureUrl,
  'title': s.title,
  'linkType': s.linkType.api,
  'entityId': s.linkType.needsEntity ? s.entityId : null,
  'url': s.linkType.needsUrl ? s.url : null,
  'displayOrder': s.displayOrder,
  'published': s.published,
  'startDate': s.startDate?.toUtc().toIso8601String(),
  'endDate': s.endDate?.toUtc().toIso8601String(),
};
