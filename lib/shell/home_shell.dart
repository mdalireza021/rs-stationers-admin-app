import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/permissions.dart';
import '../core/ui/theme_mode.dart';
import '../core/ui/tokens.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import 'areas.dart';

/// App frame: a permanent side menu on wide screens, a drawer and bottom bar on phones.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.location, required this.child});
  final String location;
  final Widget child;

  AdminArea get _current => areaForPath(location) ?? adminAreas.first;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = Breakpoints.isWide(context);
    final area = _current;
    final denied = ref.watch(deniedPermissionsProvider);
    final areas = allowedAreas(denied);
    final primary = [
      for (final p in primaryPaths)
        if (areas.any((a) => a.path == p)) p,
    ];
    ref.listen(deniedPermissionsProvider, (before, now) {
      final lost = now.difference(before ?? const {});
      if (lost.isEmpty) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Your account cannot use ${lost.join(', ')}. Those sections are hidden.',
            ),
          ),
        );
    });
    final menu = _Menu(
      areas: areas,
      selected: area,
      onSelect: (a) {
        if (!wide) Navigator.of(context).maybePop();
        context.go(a.path);
      },
    );

    final actions = [
      IconButton(
        tooltip: 'Toggle theme',
        icon: Icon(
          Theme.of(context).brightness == Brightness.dark
              ? Icons.light_mode_outlined
              : Icons.dark_mode_outlined,
        ),
        onPressed: () => ref
            .read(themeModeProvider.notifier)
            .toggle(Theme.of(context).brightness),
      ),
      IconButton(
        tooltip: 'Sign out',
        icon: const Icon(Icons.logout),
        onPressed: () => ref.read(authControllerProvider.notifier).logout(),
      ),
    ];

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            SizedBox(
              width: 264,
              child: Material(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child: SafeArea(child: menu),
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Scaffold(
                appBar: AppBar(title: Text(area.title), actions: actions),
                body: child,
              ),
            ),
          ],
        ),
      );
    }

    final idx = primary.indexOf(area.path);
    return Scaffold(
      appBar: AppBar(title: Text(area.title), actions: actions),
      drawer: Drawer(child: SafeArea(child: menu)),
      body: child,
      bottomNavigationBar: primary.isEmpty
          ? null
          : Builder(
              builder: (context) => NavigationBar(
                selectedIndex: idx == -1 ? primary.length : idx,
                onDestinationSelected: (i) {
                  if (i == primary.length) {
                    Scaffold.of(context).openDrawer();
                  } else {
                    context.go(primary[i]);
                  }
                },
                destinations: [
                  for (final p in primary)
                    NavigationDestination(
                      icon: Icon(areas.firstWhere((a) => a.path == p).icon),
                      label: areas.firstWhere((a) => a.path == p).title,
                    ),
                  const NavigationDestination(
                    icon: Icon(Icons.menu),
                    label: 'More',
                  ),
                ],
              ),
            ),
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu({
    required this.areas,
    required this.selected,
    required this.onSelect,
  });
  final List<AdminArea> areas;
  final AdminArea selected;
  final ValueChanged<AdminArea> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: Gap.md),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.md),
          child: Row(
            children: [
              Icon(Icons.storefront_rounded, color: t.colorScheme.primary),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: Text(
                  'RS Stationers',
                  overflow: TextOverflow.ellipsis,
                  style: t.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        for (final g in NavGroup.values)
          if (areas.any((a) => a.group == g)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Gap.md,
                Gap.md,
                Gap.md,
                Gap.xs,
              ),
              child: Text(
                g.label.toUpperCase(),
                style: t.textTheme.labelSmall?.copyWith(
                  color: t.colorScheme.onSurfaceVariant,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            for (final a in areas.where((a) => a.group == g))
              ListTile(
                dense: true,
                selected: a.path == selected.path,
                selectedTileColor: t.colorScheme.secondaryContainer,
                leading: Icon(a.icon),
                title: Text(a.title),
                onTap: () => onSelect(a),
              ),
          ],
      ],
    );
  }
}
