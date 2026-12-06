import 'package:flutter/material.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/manufacturer_summary.dart';
import '../providers/manufacturers_providers.dart';

class ManufacturersScreen extends StatelessWidget {
  const ManufacturersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SimpleListScreen<ManufacturerSummary>(
      provider: manufacturersListProvider,
      itemBuilder: (context, item) => ListCard(
        title: item.name,
        subtitle: '/${item.seName}',

        trailing: StatusBadge(
          item.published ? 'Published' : 'Hidden',
          tone: item.published ? BadgeTone.success : BadgeTone.neutral,
        ),
      ),
    );
  }
}
