import '../../domain/entities/manufacturer_summary.dart';

class ManufacturerSummaryModel extends ManufacturerSummary {
  const ManufacturerSummaryModel({
    required super.manufacturerId,
    required super.name,
    required super.seName,
    required super.published,
    required super.displayOrder,
  });

  factory ManufacturerSummaryModel.fromJson(Map<String, dynamic> j) =>
      ManufacturerSummaryModel(
        manufacturerId: (j['manufacturerId'] as num).toInt(),
        name: j['name'] as String,
        seName: j['seName'] as String,
        published: j['published'] as bool? ?? false,
        displayOrder: (j['displayOrder'] as num).toInt(),
      );
}
