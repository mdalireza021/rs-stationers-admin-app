import '../../domain/entities/manufacturer_detail.dart';

ManufacturerDetail manufacturerDetailFromJson(Map<String, dynamic> j) =>
    ManufacturerDetail(
      manufacturerId: (j['manufacturerId'] as num).toInt(),
      input: ManufacturerInput(
        name: j['name'] as String,
        seName: j['seName'] as String?,
        description: j['description'] as String?,
        pictureUrl: j['pictureUrl'] as String?,
        published: (j['published'] as bool?) ?? true,
        displayOrder: (j['displayOrder'] as num?)?.toInt() ?? 0,
      ),
    );

Map<String, dynamic> manufacturerInputToJson(ManufacturerInput m) => {
  'name': m.name,
  'seName': m.seName,
  'description': m.description,
  'pictureUrl': m.pictureUrl,
  'published': m.published,
  'displayOrder': m.displayOrder,
};
