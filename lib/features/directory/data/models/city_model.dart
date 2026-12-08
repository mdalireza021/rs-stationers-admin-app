import '../../domain/entities/city.dart';

class CityModel extends City {
  const CityModel({
    required super.cityId,
    required super.districtId,
    required super.name,
    required super.published,
    required super.displayOrder,
  });

  factory CityModel.fromJson(Map<String, dynamic> j) => CityModel(
    cityId: (j['cityId'] as num).toInt(),
    districtId: (j['districtId'] as num).toInt(),
    name: j['name'] as String,
    published: j['published'] as bool? ?? false,
    displayOrder: (j['displayOrder'] as num?)?.toInt() ?? 0,
  );
}
