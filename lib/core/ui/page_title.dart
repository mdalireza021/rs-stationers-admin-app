import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The app bar title of a detail or form page. Wide screens show where it
/// sits ("Orders › #1042"); phones have only room for the title.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key, this.section});
  final String title;
  final String? section;

  @override
  Widget build(BuildContext context) {
    if (section == null || !Breakpoints.isWide(context)) return Text(title);
    final s = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(section!, style: TextStyle(color: s.onSurfaceVariant)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.xs),
          child: Icon(Icons.chevron_right_rounded, color: s.outline),
        ),
        Flexible(child: Text(title, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}
