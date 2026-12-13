class ManufacturerSummary {
  const ManufacturerSummary({
    required this.manufacturerId,
    required this.name,
    required this.seName,
    required this.published,
    required this.displayOrder,
  });

  final int manufacturerId;
  final String name;
  final String seName;
  final bool published;
  final int displayOrder;
}
