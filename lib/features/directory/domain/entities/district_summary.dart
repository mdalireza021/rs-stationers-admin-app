class DistrictSummary {
  const DistrictSummary({
    required this.districtId,
    required this.name,
    required this.published,
    required this.displayOrder,
    required this.cityCount,
  });

  final int districtId;
  final String name;
  final bool published;
  final int displayOrder;
  final int cityCount;
}
