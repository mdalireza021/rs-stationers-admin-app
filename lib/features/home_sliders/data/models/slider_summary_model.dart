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
  });

  factory SliderSummaryModel.fromJson(Map<String, dynamic> j) =>
      SliderSummaryModel(
        sliderId: (j['sliderId'] as num).toInt(),
        pictureUrl: j['pictureUrl'] as String,
        title: j['title'] as String?,
        linkType: j['linkType'] as String,
        displayOrder: (j['displayOrder'] as num).toInt(),
        published: j['published'] as bool? ?? false,
        startDate: parseDate(j['startDate']),
        endDate: parseDate(j['endDate']),
      );
}
