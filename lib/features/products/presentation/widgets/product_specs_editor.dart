import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/tokens.dart';
import '../../domain/entities/product_detail.dart';

/// Edits the specification table: rows of name and value, added, removed and
/// dragged into order. Reports the rows in order, numbered from 0.
class ProductSpecsEditor extends StatefulWidget {
  const ProductSpecsEditor({
    super.key,
    required this.initial,
    required this.onChanged,
    this.enabled = true,
  });

  final List<ProductSpecification> initial;
  final ValueChanged<List<ProductSpecification>> onChanged;
  final bool enabled;

  @override
  State<ProductSpecsEditor> createState() => _ProductSpecsEditorState();
}

class _Row {
  _Row(String name, String value)
    : id = _next++,
      name = TextEditingController(text: name),
      value = TextEditingController(text: value);
  static int _next = 0;
  final int id;
  final TextEditingController name;
  final TextEditingController value;

  void dispose() {
    name.dispose();
    value.dispose();
  }
}

class _ProductSpecsEditorState extends State<ProductSpecsEditor> {
  late final List<_Row> _rows = [
    for (final s in [
      ...widget.initial,
    ]..sort((a, b) => a.displayOrder.compareTo(b.displayOrder)))
      _Row(s.name, s.value),
  ];

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  void _report() => widget.onChanged([
    for (var i = 0; i < _rows.length; i++)
      ProductSpecification(
        name: _rows[i].name.text.trim(),
        value: _rows[i].value.text.trim(),
        displayOrder: i,
      ),
  ]);

  void _add() {
    setState(() => _rows.add(_Row('', '')));
    _report();
  }

  void _remove(_Row r) {
    setState(() => _rows.remove(r));
    r.dispose();
    _report();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final wide = Breakpoints.isWide(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_rows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.sm),
            child: Text(
              'No specifications. Add rows like Material: Canvas.',
              style: t.textTheme.bodySmall,
            ),
          )
        else
          ReorderableListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            onReorderItem: (from, to) {
              setState(() => _rows.insert(to, _rows.removeAt(from)));
              _report();
            },
            children: [
              for (var i = 0; i < _rows.length; i++)
                Padding(
                  key: ValueKey(_rows[i].id),
                  padding: const EdgeInsets.only(bottom: Gap.sm),
                  child: Flex(
                    direction: wide ? Axis.horizontal : Axis.vertical,
                    crossAxisAlignment: wide
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.stretch,
                    children: [
                      if (wide)
                        ReorderableDragStartListener(
                          index: i,
                          enabled: widget.enabled,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              0,
                              14,
                              Gap.sm,
                              0,
                            ),
                            child: Icon(
                              Icons.drag_indicator_rounded,
                              color: s.onSurfaceVariant,
                              semanticLabel: 'Drag to reorder',
                            ),
                          ),
                        ),
                      _field(
                        wide,
                        2,
                        TextFormField(
                          controller: _rows[i].name,
                          enabled: widget.enabled,
                          decoration: const InputDecoration(labelText: 'Name'),
                          onChanged: (_) => _report(),
                          validator: (v) =>
                              (v ?? '').trim().isEmpty &&
                                  _rows[i].value.text.trim().isNotEmpty
                              ? 'Name the value'
                              : null,
                        ),
                      ),
                      const SizedBox(width: Gap.sm, height: Gap.sm),
                      _field(
                        wide,
                        3,
                        TextFormField(
                          controller: _rows[i].value,
                          enabled: widget.enabled,
                          decoration: const InputDecoration(labelText: 'Value'),
                          onChanged: (_) => _report(),
                          validator: (v) =>
                              (v ?? '').trim().isEmpty &&
                                  _rows[i].name.text.trim().isNotEmpty
                              ? 'Give a value'
                              : null,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!wide) ...[
                            IconButton(
                              tooltip: 'Move up',
                              onPressed: widget.enabled && i > 0
                                  ? () {
                                      setState(
                                        () => _rows.insert(
                                          i - 1,
                                          _rows.removeAt(i),
                                        ),
                                      );
                                      _report();
                                    }
                                  : null,
                              icon: const Icon(Icons.arrow_upward_rounded),
                            ),
                            IconButton(
                              tooltip: 'Move down',
                              onPressed: widget.enabled && i < _rows.length - 1
                                  ? () {
                                      setState(
                                        () => _rows.insert(
                                          i + 1,
                                          _rows.removeAt(i),
                                        ),
                                      );
                                      _report();
                                    }
                                  : null,
                              icon: const Icon(Icons.arrow_downward_rounded),
                            ),
                          ],
                          IconButton(
                            tooltip: 'Remove row',
                            color: s.error,
                            onPressed: widget.enabled
                                ? () => _remove(_rows[i])
                                : null,
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: widget.enabled ? _add : null,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add row'),
          ),
        ),
      ],
    );
  }

  Widget _field(bool wide, int flex, Widget child) =>
      wide ? Expanded(flex: flex, child: child) : child;
}
