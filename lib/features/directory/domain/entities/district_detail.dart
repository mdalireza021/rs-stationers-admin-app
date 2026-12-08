import 'city.dart';
import 'district_summary.dart';

/// A district with every city of it, published or not.
class DistrictDetail extends DistrictSummary {
  const DistrictDetail({
    required super.districtId,
    required super.name,
    required super.published,
    required super.displayOrder,
    required super.cityCount,
    this.cities = const [],
  });

  final List<City> cities;

  /// The API deletes only an unpublished district without cities.
  bool get deletable => !published && cities.isEmpty && cityCount == 0;
}
