import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/permissions.dart';
import '../core/files/files_providers.dart';
import '../core/notifications/notifications_providers.dart';
import '../core/ui/feedback.dart';
import '../core/ui/forms/form_submit.dart';
import '../core/ui/forms/search_field.dart';
import '../core/ui/forms/unsaved_changes.dart';
import '../core/ui/theme_mode.dart';
import '../core/ui/tokens.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import 'areas.dart';
import 'nav_state.dart';

/// App frame.
///
/// - Wide screens: a side menu (searchable, groups fold away) that collapses
///   to an icon rail, and a breadcrumb in the app bar.
/// - Phones: a drawer and a bottom bar with the four main areas plus More.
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
    Future<void> goTo(String path) async {
      if (path != area.path && ref.read(unsavedChangesProvider)) {
        if (!await confirmDiscard(context)) return;
      }
      if (context.mounted) context.go(path);
    }

    ref.listen(deniedPermissionsProvider, (before, now) {
      final lost = now.difference(before ?? const {});
      if (lost.isEmpty) return;
      AppToast.info(
        context,
        'Your account cannot use ${lost.join(', ')}. Those sections are hidden.',
      );
    });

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
        onPressed: () async {
          if (await confirmDialog(
            context,
            title: 'Sign out?',
            message: 'You will need to sign in again to use the admin app.',
            confirm: 'Sign out',
          )) {
            ref.read(fileSaverProvider).clear().catchError((_) {});
            // Invoices hold customer details: remove them and their notices.
            ref.read(downloadStoreProvider).clear().catchError((_) {});
            ref.read(localNotifierProvider).cancelAll().catchError((_) {});
            ref.read(authControllerProvider.notifier).logout();
          }
        },
      ),
      const SizedBox(width: Gap.xs),
    ];

    if (wide) {
      final collapsed = ref.watch(navCollapsedProvider);
      return Scaffold(
        body: Row(
          children: [
            AnimatedContainer(
              duration: Motion.normal,
              curve: Motion.curve,
              width: collapsed ? 76 : 272,
              child: Material(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                // Laid out at its final width and clipped while the width
                // animates, so the rows never have to squeeze.
                child: ClipRect(
                  child: OverflowBox(
                    alignment: AlignmentDirectional.topStart,
                    minWidth: collapsed ? 76 : 272,
                    maxWidth: collapsed ? 76 : 272,
                    child: SafeArea(
                      right: false,
                      child: _SideMenu(
                        areas: areas,
                        selected: area,
                        collapsed: collapsed,
                        onSelect: (a) => goTo(a.path),
                        onToggle: () =>
                            ref.read(navCollapsedProvider.notifier).toggle(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Scaffold(
                appBar: AppBar(
                  title: _Breadcrumb(area: area),
                  actions: actions,
                ),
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
      drawer: Drawer(
        child: SafeArea(
          child: _SideMenu(
            areas: areas,
            selected: area,
            collapsed: false,
            onSelect: (a) {
              Navigator.of(context).pop();
              goTo(a.path);
            },
          ),
        ),
      ),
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
                    goTo(primary[i]);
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

/// "Sales › Orders" above the content on wide screens.
class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({required this.area});
  final AdminArea area;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          area.group.label,
          style: t.textTheme.titleMedium?.copyWith(
            color: t.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
          child: Icon(
            Icons.chevron_right_rounded,
            size: IconSizes.md,
            color: t.colorScheme.outline,
          ),
        ),
        Flexible(
          child: Text(
            area.title,
            overflow: TextOverflow.ellipsis,
            style: t.textTheme.titleLarge,
          ),
        ),
      ],
    );
  }
}

class _SideMenu extends StatefulWidget {
  const _SideMenu({
    required this.areas,
    required this.selected,
    required this.collapsed,
    required this.onSelect,
    this.onToggle,
  });
  final List<AdminArea> areas;
  final AdminArea selected;
  final bool collapsed;
  final ValueChanged<AdminArea> onSelect;

  /// Shows the collapse button (wide screens only).
  final VoidCallback? onToggle;

  @override
  State<_SideMenu> createState() => _SideMenuState();
}

class _SideMenuState extends State<_SideMenu> {
  final _filter = TextEditingController();
  final _folded = <NavGroup>{};

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final q = _filter.text.trim().toLowerCase();
    final shown = [
      for (final a in widget.areas)
        if (q.isEmpty || a.title.toLowerCase().contains(q)) a,
    ];

    if (widget.collapsed) {
      return Column(
        children: [
          const SizedBox(height: Gap.sm),
          IconButton(
            tooltip: 'Expand menu',
            onPressed: widget.onToggle,
            icon: const Icon(Icons.menu_open_rounded),
          ),
          const Divider(indent: Gap.md, endIndent: Gap.md),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: Gap.sm),
              children: [
                for (final a in widget.areas)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Gap.sm + 4,
                      vertical: 2,
                    ),
                    child: Tooltip(
                      message: a.title,
                      preferBelow: false,
                      child: Semantics(
                        label: a.title,
                        selected: a.path == widget.selected.path,
                        button: true,
                        child: Material(
                          color: a.path == widget.selected.path
                              ? s.secondaryContainer
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(Radii.md),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(Radii.md),
                            onTap: () => widget.onSelect(a),
                            child: SizedBox(
                              height: 44,
                              child: Icon(
                                a.icon,
                                color: a.path == widget.selected.path
                                    ? s.onSecondaryContainer
                                    : s.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.xs, Gap.sm),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: s.primaryContainer,
                  borderRadius: BorderRadius.circular(Radii.sm),
                ),
                child: Icon(
                  Icons.storefront_rounded,
                  size: IconSizes.md,
                  color: s.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: Gap.sm + 2),
              Expanded(
                child: Text(
                  'RS Stationers',
                  overflow: TextOverflow.ellipsis,
                  style: t.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (widget.onToggle != null)
                IconButton(
                  tooltip: 'Collapse menu',
                  onPressed: widget.onToggle,
                  icon: const Icon(Icons.menu_rounded),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.sm + 4, 0, Gap.sm + 4, Gap.sm),
          child: AppSearchField(
            controller: _filter,
            hint: 'Find a section',
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? Center(
                  child: Text(
                    'No section matches',
                    style: t.textTheme.bodySmall,
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(Gap.sm, 0, Gap.sm, Gap.md),
                  children: [
                    for (final g in NavGroup.values)
                      if (shown.any((a) => a.group == g)) ...[
                        _GroupHeader(
                          label: g.label,
                          folded: q.isEmpty && _folded.contains(g),
                          onTap: () => setState(
                            () => _folded.contains(g)
                                ? _folded.remove(g)
                                : _folded.add(g),
                          ),
                        ),
                        if (q.isNotEmpty || !_folded.contains(g))
                          for (final a in shown.where((a) => a.group == g))
                            Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: ListTile(
                                minTileHeight: 44,
                                minLeadingWidth: 20,
                                horizontalTitleGap: Gap.sm + 4,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: Gap.sm + 4,
                                ),
                                selected: a.path == widget.selected.path,
                                selectedTileColor: s.primary.withValues(
                                  alpha: 0.08,
                                ),
                                selectedColor: s.primary,
                                leading: Icon(a.icon, size: IconSizes.md),
                                title: Text(
                                  a.title,
                                  style: t.textTheme.bodyMedium?.copyWith(
                                    fontSize: 14.5,
                                    fontWeight: a.path == widget.selected.path
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: a.path == widget.selected.path
                                        ? s.primary
                                        : s.onSurface,
                                  ),
                                ),
                                onTap: () => widget.onSelect(a),
                              ),
                            ),
                      ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    required this.label,
    required this.folded,
    required this.onTap,
  });
  final String label;
  final bool folded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.sm),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.sm, Gap.md, Gap.sm, Gap.xs),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label.toUpperCase(),
                style: t.textTheme.labelSmall?.copyWith(
                  color: t.colorScheme.onSurfaceVariant,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            AnimatedRotation(
              turns: folded ? -0.25 : 0,
              duration: Motion.fast,
              child: Icon(
                Icons.expand_more_rounded,
                size: IconSizes.sm,
                color: t.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
