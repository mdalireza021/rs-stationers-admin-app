import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/topic_summary.dart';
import '../providers/topics_providers.dart';

class TopicsScreen extends StatelessWidget {
  const TopicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PagedListScreen<TopicSummary>(
      provider: topicsControllerProvider,
      searchHint: 'Search system name or title',
      filters: [
        FilterSpec(
          key: 'published',
          label: 'State',
          options: {'true': 'Published', 'false': 'Hidden'},
        ),
      ],
      itemBuilder: (context, item) => ListCard(
        title: item.title,
        subtitle: '${item.systemName} · /page/${item.seName}',

        trailing: StatusBadge(
          item.published ? 'Published' : 'Hidden',
          tone: item.published ? BadgeTone.success : BadgeTone.neutral,
        ),
      ),
    );
  }
}
