import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/page_title.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/product_detail.dart';

/// What the editor hands back when the user taps Done.
class VariantsResult {
  const VariantsResult(this.attributes, this.combinations);
  final List<ProductAttribute> attributes;
  final List<ProductCombination> combinations;
}

class _ValueDraft {
  _ValueDraft(
    this.id, {
    this.name = '',
    this.color = '',
    this.adjustment = '0',
  });
  final int id;
  String name, color, adjustment;
  bool preSelected = false;
  int? pictureId;
}

class _AttrDraft {
  _AttrDraft(this.id, {this.name = ''});
  final int id;
  String name;
  String type = 'DropdownList';
  bool required = false;
  final values = <_ValueDraft>[];
}

class _ComboDraft {
  _ComboDraft(this.uid);
  final int uid;
  final sel = <int, int>{}; // attributeId -> valueId
  String sku = '', stock = '0', price = '', oldPrice = '';
  int? pictureId;

  /// More than one value of an attribute: not editable here, kept as it is.
  List<AttributeSelection>? locked;
}

/// Edits a product's attributes (Size, Color, ...) and its variants.
class VariantsEditorScreen extends StatefulWidget {
  const VariantsEditorScreen({
    super.key,
    required this.attributes,
    required this.combinations,
  });
  final List<ProductAttribute> attributes;
  final List<ProductCombination> combinations;

  @override
  State<VariantsEditorScreen> createState() => _VariantsEditorScreenState();
}

class _VariantsEditorScreenState extends State<VariantsEditorScreen> {
  static const _maxGenerated = 200;
  final _attrs = <_AttrDraft>[];
  final _combos = <_ComboDraft>[];
  var _uid = 0;
  List<String> _errors = const [];
  late final String _opened;

  /// Everything the user can change, to tell whether leaving would lose it.
  String _signature() => [
    for (final a in _attrs)
      [
        a.id,
        a.name,
        a.type,
        a.required,
        for (final v in a.values)
          [v.id, v.name, v.color, v.adjustment, v.preSelected],
      ],
    for (final c in _combos)
      [c.uid, c.sel, c.sku, c.stock, c.price, c.oldPrice, c.locked?.length],
  ].toString();

  @override
  void initState() {
    super.initState();
    for (final a in widget.attributes) {
      final d = _AttrDraft(a.attributeId, name: a.name)
        ..type = a.controlType
        ..required = a.isRequired;
      for (final v in a.values) {
        d.values.add(
          _ValueDraft(
              v.valueId,
              name: v.name,
              color: v.colorRgb ?? '',
              adjustment: _fmt(v.priceAdjustment),
            )
            ..preSelected = v.isPreSelected
            ..pictureId = v.pictureId,
        );
      }
      _attrs.add(d);
    }
    for (final c in widget.combinations) {
      final d = _ComboDraft(_uid++)
        ..sku = c.sku ?? ''
        ..stock = '${c.stockQuantity ?? 0}'
        ..price = c.overriddenPrice == null ? '' : _fmt(c.overriddenPrice!)
        ..oldPrice = c.overriddenOldPrice == null
            ? ''
            : _fmt(c.overriddenOldPrice!)
        ..pictureId = c.pictureId;
      final ids = c.selections.map((s) => s.attributeId).toSet();
      if (ids.length != c.selections.length) {
        d.locked = c.selections;
      } else {
        for (final s in c.selections) {
          d.sel[s.attributeId] = s.valueId;
        }
      }
      _combos.add(d);
    }
    _opened = _signature();
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  int _nextAttrId() => _attrs.fold(0, (m, a) => a.id > m ? a.id : m) + 1;

  int _nextValueId(_AttrDraft a) =>
      a.values.fold(0, (m, v) => v.id > m ? v.id : m) + 1;

  void _addAttribute() => setState(() {
    _attrs.add(_AttrDraft(_nextAttrId())..values.add(_ValueDraft(1)));
  });

  Future<void> _removeAttribute(_AttrDraft a) async {
    final used = _combos
        .where(
          (c) =>
              c.sel.containsKey(a.id) ||
              (c.locked?.any((s) => s.attributeId == a.id) ?? false),
        )
        .length;
    if (used > 0 &&
        !await confirmDialog(
          context,
          title: 'Remove attribute',
          message:
              '$used variant(s) use "${a.name}". It is removed from them, and variants left with no values are deleted.',
          confirm: 'Remove',
        )) {
      return;
    }
    setState(() {
      _attrs.remove(a);
      for (final c in _combos) {
        c.sel.remove(a.id);
        c.locked = c.locked?.where((s) => s.attributeId != a.id).toList();
      }
      _combos.removeWhere((c) => c.sel.isEmpty && (c.locked?.isEmpty ?? true));
    });
  }

  Future<void> _removeValue(_AttrDraft a, _ValueDraft v) async {
    final used = _combos
        .where(
          (c) =>
              c.sel[a.id] == v.id ||
              (c.locked?.any(
                    (s) => s.attributeId == a.id && s.valueId == v.id,
                  ) ??
                  false),
        )
        .length;
    if (used > 0 &&
        !await confirmDialog(
          context,
          title: 'Remove value',
          message: '$used variant(s) use "${v.name}" and will be deleted.',
          confirm: 'Remove',
        )) {
      return;
    }
    setState(() {
      a.values.remove(v);
      _combos.removeWhere(
        (c) =>
            c.sel[a.id] == v.id ||
            (c.locked?.any((s) => s.attributeId == a.id && s.valueId == v.id) ??
                false),
      );
    });
  }

  String _comboKey(Map<int, int> sel) =>
      (sel.entries.map((e) => '${e.key}:${e.value}').toList()..sort()).join(
        '|',
      );

  void _generate() {
    final lists = [
      for (final a in _attrs)
        if (a.type != checkboxes &&
            a.values.any((v) => v.name.trim().isNotEmpty))
          [
            for (final v in a.values)
              if (v.name.trim().isNotEmpty) (a.id, v.id),
          ],
    ];
    if (lists.isEmpty) {
      AppToast.info(context, 'Add a single-choice attribute with values first');
      return;
    }
    var all = <Map<int, int>>[{}];
    for (final l in lists) {
      all = [
        for (final base in all)
          for (final (a, v) in l) {...base, a: v},
      ];
    }
    final existing = {for (final c in _combos) _comboKey(c.sel)};
    final fresh = all.where((m) => !existing.contains(_comboKey(m))).toList();
    if (fresh.isEmpty) {
      AppToast.info(context, 'Every combination already exists');
      return;
    }
    if (_combos.length + fresh.length > _maxGenerated) {
      AppToast.info(
        context,
        'That would make more than $_maxGenerated variants. Remove some attributes or values first.',
      );
      return;
    }
    setState(() {
      for (final m in fresh) {
        _combos.add(_ComboDraft(_uid++)..sel.addAll(m));
      }
    });
    AppToast.success(context, 'Added ${fresh.length} variant(s)');
  }

  double? _price(String s) =>
      s.trim().isEmpty ? null : double.tryParse(s.trim());

  List<String> _validate() {
    final e = <String>[];
    for (final a in _attrs) {
      final label = a.name.trim().isEmpty
          ? 'An attribute'
          : '"${a.name.trim()}"';
      if (a.name.trim().isEmpty) e.add('Every attribute needs a name.');
      if (a.values.isEmpty) e.add('$label needs at least one value.');
      for (final v in a.values) {
        if (v.name.trim().isEmpty) e.add('$label has a value with no name.');
        if (double.tryParse(v.adjustment.trim()) == null) {
          e.add('$label: "${v.name}" has an invalid price adjustment.');
        }
        final c = v.color.trim();
        if (c.isNotEmpty && !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(c)) {
          e.add('$label: colour "$c" must look like #d32f2f.');
        }
      }
    }
    final seen = <String>{};
    var n = 0;
    for (final c in _combos) {
      n++;
      if (c.sel.isEmpty && c.locked == null) e.add('Variant $n has no values.');
      if (c.locked == null && !seen.add(_comboKey(c.sel))) {
        e.add('Variant $n repeats another variant.');
      }
      final stock = int.tryParse(c.stock.trim());
      if (stock == null || stock < 0) {
        e.add('Variant $n: stock must be 0 or more.');
      }
      for (final p in [c.price, c.oldPrice]) {
        if (p.trim().isNotEmpty && (_price(p) ?? 0) <= 0) {
          e.add('Variant $n: a price override must be above 0.');
        }
      }
    }
    return e.toSet().toList();
  }

  void _done() {
    final errors = _validate();
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }
    final attributes = [
      for (var i = 0; i < _attrs.length; i++)
        ProductAttribute(
          attributeId: _attrs[i].id,
          name: _attrs[i].name.trim(),
          controlType: _attrs[i].type,
          isRequired: _attrs[i].required,
          displayOrder: i,
          values: [
            for (var j = 0; j < _attrs[i].values.length; j++)
              AttributeValue(
                valueId: _attrs[i].values[j].id,
                name: _attrs[i].values[j].name.trim(),
                colorRgb:
                    _attrs[i].type == 'ColorSquares' &&
                        _attrs[i].values[j].color.trim().isNotEmpty
                    ? _attrs[i].values[j].color.trim()
                    : null,
                priceAdjustment: double.parse(
                  _attrs[i].values[j].adjustment.trim(),
                ),
                isPreSelected: _attrs[i].values[j].preSelected,
                pictureId: _attrs[i].values[j].pictureId,
                displayOrder: j,
              ),
          ],
        ),
    ];
    final order = {for (var i = 0; i < _attrs.length; i++) _attrs[i].id: i};
    final combinations = [
      for (final c in _combos)
        ProductCombination(
          selections:
              c.locked ??
              [
                for (final e
                    in (c.sel.entries.toList()..sort(
                      (a, b) =>
                          (order[a.key] ?? 0).compareTo(order[b.key] ?? 0),
                    )))
                  AttributeSelection(e.key, e.value),
              ],
          sku: c.sku.trim().isEmpty ? null : c.sku.trim(),
          stockQuantity: int.parse(c.stock.trim()),
          overriddenPrice: _price(c.price),
          overriddenOldPrice: _price(c.oldPrice),
          pictureId: c.pictureId,
        ),
    ];
    Navigator.pop(context, VariantsResult(attributes, combinations));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final page = Scaffold(
      appBar: AppBar(
        title: const PageTitle('Variants', section: 'Products'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: Gap.sm),
            child: FilledButton(onPressed: _done, child: const Text('Done')),
          ),
        ],
      ),
      // The Form only reports edits, so the discard guard stays current.
      body: Form(
        onChanged: () => setState(() {}),
        child: ListView(
          padding: const EdgeInsets.all(Gap.md),
          children: [
            if (_errors.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(bottom: Gap.md),
                padding: const EdgeInsets.all(Gap.md),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [for (final m in _errors) Text('• $m')],
                ),
              ),
            Text('Attributes', style: text.titleMedium),
            const SizedBox(height: Gap.xs),
            Text(
              'What shoppers choose, like Size or Colour. Changes apply to the product when you save it.',
              style: text.bodySmall,
            ),
            for (final a in _attrs) _attrCard(a),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _addAttribute,
                icon: const Icon(Icons.add),
                label: const Text('Add attribute'),
              ),
            ),
            const Divider(height: Gap.xl),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Variants (${_combos.length})',
                    style: text.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: _generate,
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Generate all'),
                ),
              ],
            ),
            Text(
              'Sellable choices with their own stock. With variants, any other choice cannot be bought.',
              style: text.bodySmall,
            ),
            if (_attrs.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: Gap.sm),
                child: Text('Add an attribute first.'),
              ),
            for (var i = 0; i < _combos.length; i++)
              _comboCard(_combos[i], i + 1),
            if (_attrs.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () =>
                      setState(() => _combos.add(_ComboDraft(_uid++))),
                  icon: const Icon(Icons.add),
                  label: const Text('Add variant'),
                ),
              ),
            const SizedBox(height: Gap.xl),
          ],
        ),
      ),
    );
    return UnsavedChangesGuard(
      dirty: _signature() != _opened,
      onLeave: () => Navigator.pop(context),
      child: page,
    );
  }

  Widget _attrCard(_AttrDraft a) => Card(
    key: ValueKey('attr-${a.id}'),
    margin: const EdgeInsets.only(top: Gap.md),
    child: Padding(
      padding: const EdgeInsets.all(Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Gap.sm,
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: a.name,
                  decoration: const InputDecoration(
                    labelText: 'Attribute name',
                  ),
                  onChanged: (v) => a.name = v,
                ),
              ),
              IconButton(
                tooltip: 'Remove attribute',
                onPressed: () => _removeAttribute(a),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: a.type,
                  decoration: const InputDecoration(labelText: 'Shown as'),
                  items: [
                    for (final t in attributeControlTypes)
                      DropdownMenuItem(value: t, child: Text(t)),
                  ],
                  onChanged: (v) => setState(() => a.type = v ?? a.type),
                ),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Required'),
                  value: a.required,
                  onChanged: (v) => setState(() => a.required = v),
                ),
              ),
            ],
          ),
          for (final v in a.values)
            Row(
              key: ValueKey('val-${a.id}-${v.id}'),
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    initialValue: v.name,
                    decoration: const InputDecoration(labelText: 'Value'),
                    onChanged: (x) => v.name = x,
                  ),
                ),
                const SizedBox(width: Gap.sm),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    initialValue: v.adjustment,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(labelText: '± Price'),
                    onChanged: (x) => v.adjustment = x,
                  ),
                ),
                if (a.type == 'ColorSquares') ...[
                  const SizedBox(width: Gap.sm),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      initialValue: v.color,
                      decoration: const InputDecoration(
                        labelText: 'Colour',
                        hintText: '#d32f2f',
                      ),
                      onChanged: (x) => v.color = x,
                    ),
                  ),
                ],
                Tooltip(
                  message: 'Pre-selected',
                  child: Checkbox(
                    value: v.preSelected,
                    onChanged: (x) =>
                        setState(() => v.preSelected = x ?? false),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove value',
                  onPressed: () => _removeValue(a, v),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          TextButton.icon(
            onPressed: () =>
                setState(() => a.values.add(_ValueDraft(_nextValueId(a)))),
            icon: const Icon(Icons.add),
            label: const Text('Add value'),
          ),
        ],
      ),
    ),
  );

  Widget _comboCard(_ComboDraft c, int n) {
    final locked = c.locked;
    return Card(
      key: ValueKey('combo-${c.uid}'),
      margin: const EdgeInsets.only(top: Gap.md),
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Gap.sm,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Variant $n',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Remove variant',
                  onPressed: () => setState(() => _combos.remove(c)),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            if (locked != null)
              Text(
                'Uses several values of one attribute, so its choices are kept as they are: '
                '${[for (final s in locked) _valueName(s)].join(', ')}.',
              )
            else
              Wrap(
                spacing: Gap.sm,
                runSpacing: Gap.sm,
                children: [
                  for (final a in _attrs)
                    SizedBox(
                      width: 180,
                      child: DropdownButtonFormField<int?>(
                        key: ValueKey(
                          'combo-${c.uid}-attr-${a.id}-${a.values.length}',
                        ),
                        initialValue: a.values.any((v) => v.id == c.sel[a.id])
                            ? c.sel[a.id]
                            : null,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: a.name.isEmpty ? 'Attribute' : a.name,
                        ),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('—')),
                          for (final v in a.values)
                            DropdownMenuItem(
                              value: v.id,
                              child: Text(
                                v.name.isEmpty ? 'Value ${v.id}' : v.name,
                              ),
                            ),
                        ],
                        onChanged: (x) => setState(
                          () =>
                              x == null ? c.sel.remove(a.id) : c.sel[a.id] = x,
                        ),
                      ),
                    ),
                ],
              ),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              children: [
                _small('SKU', c.sku, (x) => c.sku = x, width: 160),
                _small('Stock', c.stock, (x) => c.stock = x, number: true),
                _small(
                  'Price (৳)',
                  c.price,
                  (x) => c.price = x,
                  number: true,
                  hint: 'Base',
                ),
                _small(
                  'Old price (৳)',
                  c.oldPrice,
                  (x) => c.oldPrice = x,
                  number: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _valueName(AttributeSelection s) {
    for (final a in _attrs) {
      if (a.id != s.attributeId) continue;
      for (final v in a.values) {
        if (v.id == s.valueId) return '${a.name}: ${v.name}';
      }
    }
    return '#${s.attributeId}:${s.valueId}';
  }

  Widget _small(
    String label,
    String initial,
    ValueChanged<String> on, {
    bool number = false,
    double width = 120,
    String? hint,
  }) => SizedBox(
    width: width,
    child: TextFormField(
      initialValue: initial,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      decoration: InputDecoration(labelText: label, hintText: hint),
      onChanged: on,
    ),
  );
}
