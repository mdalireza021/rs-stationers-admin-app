import 'package:flutter/material.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/slider_summary.dart';
import '../providers/home_sliders_providers.dart';

class HomeSlidersScreen extends StatelessWidget {
  const HomeSlidersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SimpleListScreen<SliderSummary>(
      provider: homeSlidersListProvider,
      itemBuilder: (context, item) => ListCard(
        title: item.title ?? 'Slide #${item.sliderId}',
        subtitle: 'Links to: ${item.linkType} · order ${item.displayOrder}',
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            item.pictureUrl,
            width: 72,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox(
              width: 72,
              height: 48,
              child: Icon(Icons.image_not_supported_outlined),
            ),
          ),
        ),
        trailing: StatusBadge(
          item.published ? 'Live' : 'Hidden',
          tone: item.published ? BadgeTone.success : BadgeTone.neutral,
        ),
      ),
    );
  }
}
