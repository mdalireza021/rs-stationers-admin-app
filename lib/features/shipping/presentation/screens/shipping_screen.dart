import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/shipping_method.dart';
import '../providers/shipping_providers.dart';

class ShippingScreen extends StatelessWidget {
  const ShippingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SimpleListScreen<ShippingMethod>(
      provider: shippingListProvider,
      itemBuilder: (context, item) => ListCard(
        title: item.name,
        subtitle: item.description,

        trailing: StatusBadge(
          item.active ? 'Active' : 'Inactive',
          tone: item.active ? BadgeTone.success : BadgeTone.neutral,
        ),
      ),
    );
  }
}
