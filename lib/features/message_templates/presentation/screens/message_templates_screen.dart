import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/message_template_summary.dart';
import '../providers/message_templates_providers.dart';

class MessageTemplatesScreen extends StatelessWidget {
  const MessageTemplatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SimpleListScreen<MessageTemplateSummary>(
      provider: messageTemplatesListProvider,
      itemBuilder: (context, item) => ListCard(
        title: item.name,
        subtitle: item.description,

        trailing: StatusBadge(
          item.customized && item.isActive ? 'Custom' : 'Default',
          tone: item.customized && item.isActive
              ? BadgeTone.info
              : BadgeTone.neutral,
        ),
      ),
    );
  }
}
