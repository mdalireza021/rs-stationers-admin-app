import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// The one search box: a magnifier, a placeholder, and a clear button once
/// there is text. Pass a [controller] to read or set the text from outside.
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    super.key,
    this.controller,
    this.hint = 'Search',
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.enabled = true,
    this.trailing,
  });
  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus, enabled;

  /// Shown inside the box after the clear button, e.g. a scan button.
  final Widget? trailing;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  TextEditingController? _own;
  TextEditingController get _c =>
      widget.controller ?? (_own ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _c.addListener(_changed);
  }

  @override
  void didUpdateWidget(AppSearchField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      (old.controller ?? _own)?.removeListener(_changed);
      _c.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _c.removeListener(_changed);
    _own?.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _clear() {
    _c.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final has = _c.text.isNotEmpty;
    return TextField(
      controller: _c,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      textInputAction: TextInputAction.search,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      decoration: InputDecoration(
        hintText: widget.hint,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        prefixIcon: const Icon(Icons.search_rounded, size: IconSizes.md),
        suffixIcon: !has && widget.trailing == null
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (has)
                    IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded, size: IconSizes.md),
                      onPressed: _clear,
                    ),
                  ?widget.trailing,
                ],
              ),
      ),
    );
  }
}
