/// The editable fields of a district or a city: both take the same body.
class PlaceInput {
  const PlaceInput({
    required this.name,
    this.published = true,
    this.displayOrder = 0,
  });

  /// Unique among districts, or among the cities of a district (case ignored).
  final String name;

  /// Unpublished places are hidden from customers and cannot be chosen for an
  /// address or a shipping rate.
  final bool published;

  /// Lowest first.
  final int displayOrder;

  PlaceInput copyWith({String? name, bool? published, int? displayOrder}) =>
      PlaceInput(
        name: name ?? this.name,
        published: published ?? this.published,
        displayOrder: displayOrder ?? this.displayOrder,
      );
}
