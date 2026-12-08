class City {
  const City({
    required this.cityId,
    required this.districtId,
    required this.name,
    required this.published,
    required this.displayOrder,
  });

  final int cityId;
  final int districtId;
  final String name;
  final bool published;
  final int displayOrder;
}
