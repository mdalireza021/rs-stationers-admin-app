import '../../domain/entities/district_detail.dart';
import '../../domain/entities/place_input.dart';
import 'city_model.dart';

class DistrictDetailModel extends DistrictDetail {
  const DistrictDetailModel({
    required super.districtId,
    required super.name,
    required super.published,
    required super.displayOrder,
    required super.cityCount,
    super.cities,
  });

  factory DistrictDetailModel.fromJson(Map<String, dynamic> j) {
    final cities = [
      for (final c in j['cities'] as List? ?? const [])
        CityModel.fromJson(c as Map<String, dynamic>),
    ];
    return DistrictDetailModel(
      districtId: (j['districtId'] as num).toInt(),
      name: j['name'] as String,
      published: j['published'] as bool? ?? false,
      displayOrder: (j['displayOrder'] as num?)?.toInt() ?? 0,
      cityCount: (j['cityCount'] as num?)?.toInt() ?? cities.length,
      cities: cities,
    );
  }
}

Map<String, dynamic> placeInputToJson(PlaceInput i) => {
  'name': i.name,
  'published': i.published,
  'displayOrder': i.displayOrder,
};
