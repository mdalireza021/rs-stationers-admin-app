import '../../domain/entities/district_summary.dart';

class DistrictSummaryModel extends DistrictSummary {
  const DistrictSummaryModel({
    required super.districtId,
    required super.name,
    required super.published,
    required super.displayOrder,
    required super.cityCount,
  });

  factory DistrictSummaryModel.fromJson(Map<String, dynamic> j) =>
      DistrictSummaryModel(
        districtId: (j['districtId'] as num).toInt(),
        name: j['name'] as String,
        published: j['published'] as bool? ?? false,
        displayOrder: (j['displayOrder'] as num).toInt(),
        cityCount: (j['cityCount'] as num).toInt(),
      );
}
