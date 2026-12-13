/// What the form edits, and what create/replace send.
class ManufacturerInput {
  const ManufacturerInput({
    required this.name,
    this.seName,
    this.description,
    this.pictureUrl,
    this.published = true,
    this.displayOrder = 0,
  });

  final String name;
  final String? seName;
  final String? description;
  final String? pictureUrl;
  final bool published;
  final int displayOrder;
}

class ManufacturerDetail {
  const ManufacturerDetail({required this.manufacturerId, required this.input});
  final int manufacturerId;
  final ManufacturerInput input;

  String get name => input.name;
}
