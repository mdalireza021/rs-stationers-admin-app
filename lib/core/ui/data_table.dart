import 'package:material_ui/material_ui.dart';

import 'paged_list.dart' show pageSizeOptions;
import 'tokens.dart';
import 'typography.dart';

/// One column of an [AppDataTable].
class TableColumnSpec<T> {
  const TableColumnSpec(
    this.label,
    this.cell, {
    this.flex = 2,
    this.width,
    this.numeric = false,
    this.id,
    this.hideable = false,
    this.header,
  });

  final String label;

  /// Names the column for the column menu; defaults to [label].
  final String? id;

  /// Listed in the column menu, so it can be hidden.
  final bool hideable;

  /// Replaces the label in the header row (for example a select-all box).
  final Widget Function(BuildContext context)? header;

  String get key => id ?? label;
  final Widget Function(BuildContext context, T row) cell;

  /// Share of the free width; ignored when [width] is set.
  final int flex;
  final double? width;

  /// Right-aligned with tabular figures.
  final bool numeric;

  /// A plain-text column.
  static TableColumnSpec<T> text<T>(
    String label,
    String Function(T row) value, {
    int flex = 2,
    double? width,
    bool numeric = false,
    bool strong = false,
    bool hideable = false,
  }) => TableColumnSpec<T>(
    label,
    (context, row) => Text(
      value(row),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: numeric ? TextAlign.end : TextAlign.start,
      style: strong ? Theme.of(context).textTheme.titleSmall?.tabular : null,
    ),
    flex: flex,
    width: width,
    numeric: numeric,
    hideable: hideable,
  );
}

/// A dense, hoverable table with a sticky header, for wide screens.
class AppDataTable<T> extends StatelessWidget {
  const AppDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.onRowTap,
    this.controller,
    this.busy = false,
    this.isSelected,
  });

  /// Highlights selected rows.
  final bool Function(T row)? isSelected;

  final List<TableColumnSpec<T>> columns;
  final List<T> rows;
  final ValueChanged<T>? onRowTap;
  final ScrollController? controller;

  /// Dims the rows while a new page loads.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final header = DefaultTextStyle.merge(
      style: t.dataTableTheme.headingTextStyle,
      child: _Row(
        columns: columns,
        height: 44,
        color: s.surfaceContainerLow,
        cells: [
          for (final c in columns)
            if (c.header != null)
              c.header!(context)
            else
              Text(
                c.label.toUpperCase(),
                textAlign: c.numeric ? TextAlign.end : TextAlign.start,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(letterSpacing: 0.6, fontSize: 11.5),
              ),
        ],
      ),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          header,
          const Divider(),
          Expanded(
            child: AnimatedOpacity(
              duration: Motion.fast,
              opacity: busy ? 0.5 : 1,
              child: DefaultTextStyle.merge(
                style: t.dataTableTheme.dataTextStyle,
                child: ListView.separated(
                  controller: controller,
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, i) => _HoverRow<T>(
                    row: rows[i],
                    columns: columns,
                    onTap: onRowTap,
                    selected: isSelected?.call(rows[i]) ?? false,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HoverRow<T> extends StatelessWidget {
  const _HoverRow({
    required this.row,
    required this.columns,
    this.onTap,
    this.selected = false,
  });
  final bool selected;
  final T row;
  final List<TableColumnSpec<T>> columns;
  final ValueChanged<T>? onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Material(
      color: selected ? s.primary.withValues(alpha: 0.07) : Colors.transparent,
      child: InkWell(
        onTap: onTap == null ? null : () => onTap!(row),
        hoverColor: s.primary.withValues(alpha: 0.04),
        child: _Row(
          columns: columns,
          minHeight: 52,
          cells: [for (final c in columns) c.cell(context, row)],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.columns,
    required this.cells,
    this.height,
    this.minHeight,
    this.color,
  });
  final List<TableColumnSpec<dynamic>> columns;
  final List<Widget> cells;
  final double? height;
  final double? minHeight;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      constraints: BoxConstraints(minHeight: minHeight ?? 0),
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 6),
      child: Row(
        children: [
          for (var i = 0; i < columns.length; i++) ...[
            if (i > 0) const SizedBox(width: Gap.lg - 4),
            _sized(
              columns[i],
              Align(
                alignment: columns[i].numeric
                    ? AlignmentDirectional.centerEnd
                    : AlignmentDirectional.centerStart,
                child: cells[i],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sized(TableColumnSpec<dynamic> c, Widget child) => c.width != null
      ? SizedBox(width: c.width, child: child)
      : Expanded(flex: c.flex, child: child);
}

/// The page numbers to show around [current] out of [total]; null is a gap.
///
/// Always shows the first and last page and [around] pages on each side of
/// the current one, e.g. `1 … 4 5 6 … 20`.
List<int?> pageWindow(int current, int total, {int around = 1}) {
  if (total <= 0) return const [1];
  if (total <= 5 + around * 2) return [for (var i = 1; i <= total; i++) i];
  final out = <int?>[1];
  var from = (current - around).clamp(2, total - 1);
  var to = (current + around).clamp(2, total - 1);
  // Keep the window the same width near the ends.
  if (current <= around + 2) to = 2 + around * 2 + 1;
  if (current >= total - around - 1) from = total - around * 2 - 2;
  if (from > 2) out.add(null);
  for (var i = from; i <= to; i++) {
    out.add(i);
  }
  if (to < total - 1) out.add(null);
  out.add(total);
  return out;
}

/// First / previous / numbered pages / next / last, the page size and
/// "21–40 of 312".
class PaginationBar extends StatelessWidget {
  const PaginationBar({
    super.key,
    required this.page,
    required this.totalPages,
    required this.totalCount,
    required this.pageSize,
    required this.onPage,
    this.onPageSize,
    this.enabled = true,
  });

  final int page, totalPages, totalCount, pageSize;
  final ValueChanged<int> onPage;
  final ValueChanged<int>? onPageSize;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final first = totalCount == 0 ? 0 : (page - 1) * pageSize + 1;
    final last = (page * pageSize).clamp(0, totalCount);
    final canBack = enabled && page > 1;
    final canNext = enabled && page < totalPages;

    Widget nav(IconData icon, String tip, int to, bool on) => IconButton(
      tooltip: tip,
      icon: Icon(icon),
      onPressed: on ? () => onPage(to) : null,
    );

    // Beside the side menu a small tablet has room for far less than a
    // desktop window: page numbers go first, then the size label.
    Widget bar(double width) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.sm),
      child: Row(
        children: [
          // The count gives way first if large text leaves no room.
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    totalCount == 0
                        ? 'No results'
                        : '$first–$last of $totalCount',
                    overflow: TextOverflow.ellipsis,
                    style: t.textTheme.bodySmall?.tabular,
                  ),
                ),
                if (onPageSize != null) ...[
                  const SizedBox(width: Gap.lg),
                  if (width >= 600) ...[
                    Text('Rows per page', style: t.textTheme.bodySmall),
                    const SizedBox(width: Gap.sm),
                  ],
                  DropdownButton<int>(
                    value: pageSizeOptions.contains(pageSize) ? pageSize : null,
                    isDense: true,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final n in pageSizeOptions)
                        DropdownMenuItem(value: n, child: Text('$n')),
                    ],
                    onChanged: enabled
                        ? (v) {
                            if (v != null) onPageSize!(v);
                          }
                        : null,
                  ),
                ],
              ],
            ),
          ),
          if (width >= 600)
            nav(Icons.first_page_rounded, 'First page', 1, canBack),
          nav(Icons.chevron_left_rounded, 'Previous page', page - 1, canBack),
          if (width < 800)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.xs),
              child: Text(
                '$page / $totalPages',
                style: t.textTheme.bodySmall?.tabular,
              ),
            ),
          for (final p in width < 800 ? <int?>[] : pageWindow(page, totalPages))
            if (p == null)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: Gap.xs),
                child: Text('…'),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _PageButton(
                  page: p,
                  selected: p == page,
                  onTap: enabled && p != page ? () => onPage(p) : null,
                ),
              ),
          nav(Icons.chevron_right_rounded, 'Next page', page + 1, canNext),
          if (width >= 600)
            nav(Icons.last_page_rounded, 'Last page', totalPages, canNext),
        ],
      ),
    );

    return LayoutBuilder(builder: (_, c) => bar(c.maxWidth));
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({required this.page, required this.selected, this.onTap});
  final int page;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Page $page',
      child: Material(
        color: selected ? s.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(Radii.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.sm),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
            child: Text(
              '$page',
              style: Theme.of(context).textTheme.labelLarge?.tabular
                  .copyWith(color: selected ? s.onPrimary : s.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}
