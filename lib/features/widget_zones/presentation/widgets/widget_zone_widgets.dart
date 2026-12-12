import 'package:material_ui/material_ui.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_products/domain/entities/catalog_product.dart';
import '../../domain/entities/widget_zone.dart';

extension ZoneStatusTone on ZoneStatus {
  BadgeTone get tone => switch (this) {
    ZoneStatus.live => BadgeTone.success,
    ZoneStatus.scheduled => BadgeTone.info,
    ZoneStatus.expired => BadgeTone.warning,
    ZoneStatus.inactive => BadgeTone.neutral,
  };
}

Widget zoneStatusBadge(ZoneStatus s) => StatusBadge(s.label, tone: s.tone);

/// "Always", "From ...", "Until ..." or the two dates.
String zoneSchedule(WidgetZone z) {
  final s = z.startsAt, e = z.endsAt;
  if (s == null && e == null) return 'No dates';
  if (e == null) return 'From ${formatDhakaDateTime(s)}';
  if (s == null) return 'Until ${formatDhakaDateTime(e)}';
  return '${formatDhakaDateTime(s)} – ${formatDhakaDateTime(e)}';
}

/// "12 products, 2 hidden".
String zoneCounts(WidgetZone z) {
  final n = z.productCount;
  final base = '$n ${n == 1 ? 'product' : 'products'}';
  return z.unavailableCount > 0 ? '$base, ${z.unavailableCount} hidden' : base;
}

BadgeTone productStatusTone(ProductStatus s) => switch (s) {
  ProductStatus.active => BadgeTone.success,
  ProductStatus.draft => BadgeTone.warning,
  ProductStatus.archived => BadgeTone.neutral,
};

/// A product's picture, or a placeholder.
class ProductThumb extends StatelessWidget {
  const ProductThumb(this.url, {super.key, this.size = 44});
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: size,
      height: size,
      color: s.surfaceContainerHigh,
      child: Icon(Icons.image_outlined, color: s.outline),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: url == null
          ? placeholder
          : Image.network(
              url!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}

/// "Brand · Category" for a product row, whatever is known.
String productSubtitle(CatalogProductSummary p) =>
    [?p.brandName, ?p.categoryName].join(' · ');
