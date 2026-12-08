import '../../../../core/format.dart';
import '../../domain/entities/slider_summary.dart';

class SliderSummaryModel extends SliderSummary {
  const SliderSummaryModel({
    required super.sliderId,
    required super.pictureUrl,
    required super.title,
    required super.linkType,
    required super.displayOrder,
    required super.published,
    required super.startDate,
    required super.endDate,
    super.mobilePictureUrl,
    super.entityId,
    super.url,
    super.updatedAt,
  });

  factory SliderSummaryModel.fromJson(Map<String, dynamic> j) =>
      SliderSummaryModel(
        sliderId: (j['sliderId'] as num).toInt(),
        pictureUrl: j['pictureUrl'] as String,
        title: j['title'] as String?,
        linkType: j['linkType'] as String? ?? 'None',
        displayOrder: (j['displayOrder'] as num?)?.toInt() ?? 0,
        published: j['published'] as bool? ?? false,
        startDate: parseDate(j['startDate']),
        endDate: parseDate(j['endDate']),
        mobilePictureUrl: j['mobilePictureUrl'] as String?,
        entityId: (j['entityId'] as num?)?.toInt(),
        url: j['url'] as String?,
        updatedAt: parseDate(j['updatedAt']),
      );
}
