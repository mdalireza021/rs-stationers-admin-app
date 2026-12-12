import '../../../catalog_products/domain/entities/catalog_product.dart';

/// What customers get from a zone right now.
enum ZoneStatus {
  live('Live'),
  scheduled('Scheduled'),
  expired('Expired'),
  inactive('Inactive');

  const ZoneStatus(this.label);
  final String label;
}

class WidgetZone {
  const WidgetZone({
    required this.zoneId,
    required this.name,
    required this.systemName,
    this.description,
    required this.isActive,
    required this.isLive,
    required this.displayOrder,
    this.startsAt,
    this.endsAt,
    required this.productCount,
    required this.unavailableCount,
    this.createdAt,
    this.updatedAt,
  });

  final int zoneId;
  final String name, systemName;
  final String? description;
  final bool isActive;

  /// Active and inside its dates now: what customers see.
  final bool isLive;
  final int displayOrder;
  final DateTime? startsAt, endsAt;
  final int productCount;

  /// Products that are not `ACTIVE`, so customers do not see them.
  final int unavailableCount;
  final DateTime? createdAt, updatedAt;

  ZoneStatus get status {
    if (!isActive) return ZoneStatus.inactive;
    if (isLive) return ZoneStatus.live;
    final now = DateTime.now().toUtc();
    if (startsAt != null && startsAt!.isAfter(now)) return ZoneStatus.scheduled;
    return ZoneStatus.expired;
  }
}

/// A product in a zone: a catalog row with its place in the zone.
class ZoneProduct {
  const ZoneProduct({
    required this.product,
    required this.position,
    required this.isAvailable,
    this.assignedAt,
  });

  final CatalogProductSummary product;

  /// Place in the zone, from 0.
  final int position;

  /// Customers can see it: its status is `ACTIVE`.
  final bool isAvailable;
  final DateTime? assignedAt;

  int get id => product.id;
}

/// A zone with all its products, as every product change answers.
class ZoneProducts {
  const ZoneProducts(this.zone, this.products);
  final WidgetZone zone;
  final List<ZoneProduct> products;
}

/// A catalog product offered for a zone.
class ProductCandidate {
  const ProductCandidate({required this.product, required this.assigned});
  final CatalogProductSummary product;

  /// The zone already holds it.
  final bool assigned;
}

/// The values of the zone form.
class WidgetZoneDraft {
  const WidgetZoneDraft({
    required this.name,
    this.systemName,
    this.description,
    this.displayOrder = 0,
    this.startsAt,
    this.endsAt,
    this.isActive = true,
  });

  final String name;

  /// Null leaves it to the server (made from the name).
  final String? systemName;
  final String? description;
  final int displayOrder;
  final DateTime? startsAt, endsAt;
  final bool isActive;

  static String? _iso(DateTime? d) => d?.toUtc().toIso8601String();

  Map<String, dynamic> toCreateJson() => {
    'name': name,
    if (systemName != null) 'systemName': systemName,
    if (description != null) 'description': description,
    'displayOrder': displayOrder,
    if (startsAt != null) 'startsAt': _iso(startsAt),
    if (endsAt != null) 'endsAt': _iso(endsAt),
    'isActive': isActive,
  };

  static bool _same(DateTime? a, DateTime? b) =>
      a == null || b == null ? a == b : a.isAtSameMomentAs(b);

  /// Only what differs from [old]; a cleared description or date is sent as
  /// an explicit null. Empty when nothing changed.
  Map<String, dynamic> changesFrom(WidgetZone old) => {
    if (name != old.name) 'name': name,
    if (systemName != null && systemName != old.systemName)
      'systemName': systemName,
    if (description != old.description) 'description': description,
    if (displayOrder != old.displayOrder) 'displayOrder': displayOrder,
    if (!_same(startsAt, old.startsAt)) 'startsAt': _iso(startsAt),
    if (!_same(endsAt, old.endsAt)) 'endsAt': _iso(endsAt),
  };
}
