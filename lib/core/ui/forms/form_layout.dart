import 'package:material_ui/material_ui.dart';

import '../../error/failures.dart';
import '../page_title.dart';
import '../tokens.dart';
import '../widgets.dart';
import 'form_submit.dart';

/// Asks before a back gesture throws away unsaved edits.
class UnsavedChangesGuard extends StatelessWidget {
  const UnsavedChangesGuard({
    super.key,
    required this.dirty,
    required this.onLeave,
    required this.child,
  });
  final bool dirty;

  /// Called after the user agrees to discard (or when not dirty).
  final VoidCallback onLeave;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !dirty,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      if (await confirmDiscard(context)) onLeave();
    },
    child: child,
  );
}

/// A primary button with a busy spinner that ignores taps while busy.
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
    this.icon,
    this.expand = false,
  });
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final child = AnimatedSwitcher(
      duration: Motion.fast,
      child: busy
          ? const SizedBox.square(
              key: ValueKey('busy'),
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Row(
              key: const ValueKey('idle'),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: IconSizes.md),
                  const SizedBox(width: Gap.sm),
                ],
                Text(label),
              ],
            ),
    );
    final button = FilledButton(
      onPressed: busy ? null : onPressed,
      child: Semantics(label: busy ? '$label in progress' : null, child: child),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// The frame of every create/edit screen.
///
/// - Wide screens: Cancel and Save in the app bar.
/// - Phones: a sticky bottom bar with a full-width Save.
/// - A thin progress bar while saving, the [failure] banner on top, inputs
///   blocked while busy, and a discard prompt on back when [dirty].
class AppFormScaffold extends StatelessWidget {
  const AppFormScaffold({
    super.key,
    required this.title,
    required this.formKey,
    required this.children,
    required this.onSave,
    required this.onLeave,
    this.saving = false,
    this.uploading = false,
    this.dirty = false,
    this.failure,
    this.onChanged,
    this.saveLabel = 'Save',
    this.menu = const [],
    this.subtitle,
    this.section,
    this.sections = const [],
  });

  /// Jump links to the form's sections: a side menu on wide screens, a row
  /// of chips on phones. Empty shows none.
  final List<FormNavEntry> sections;

  /// The list this form belongs to, for the breadcrumb on wide screens.
  final String? section;
  final String title;
  final String? subtitle;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final VoidCallback onSave;

  /// The back button and Cancel; usually `FormSubmitMixin.leave`.
  final Future<void> Function({bool force}) onLeave;
  final bool saving;

  /// Holds Save back until a file upload has finished.
  final bool uploading;
  final bool dirty;
  final Failure? failure;
  final VoidCallback? onChanged;
  final String saveLabel;

  /// Overflow menu entries (for example Delete). Empty hides the menu.
  final List<FormMenuAction> menu;

  @override
  Widget build(BuildContext context) {
    final wide = Breakpoints.isWide(context);
    final save = SubmitButton(
      label: saveLabel,
      busy: saving,
      onPressed: uploading ? null : onSave,
      expand: !wide,
    );
    return UnsavedChangesGuard(
      dirty: dirty,
      onLeave: () => onLeave(force: true),
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () => onLeave()),
          title: subtitle == null
              ? PageTitle(title, section: section)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PageTitle(title, section: section),
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
          bottom: saving
              ? const PreferredSize(
                  preferredSize: Size.fromHeight(2),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              : null,
          actions: [
            if (wide) ...[
              TextButton(
                onPressed: saving ? null : () => onLeave(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: Gap.sm),
              save,
            ],
            if (menu.isNotEmpty)
              PopupMenuButton<String>(
                enabled: !saving,
                tooltip: 'More actions',
                onSelected: (id) =>
                    menu.firstWhere((m) => m.label == id).onSelected(),
                itemBuilder: (_) => [
                  for (final m in menu)
                    PopupMenuItem(
                      value: m.label,
                      child: Row(
                        children: [
                          if (m.icon != null) ...[
                            Icon(
                              m.icon,
                              size: IconSizes.md,
                              color: m.destructive
                                  ? Theme.of(context).colorScheme.error
                                  : null,
                            ),
                            const SizedBox(width: Gap.sm + 4),
                          ],
                          Flexible(
                            child: Text(
                              m.label,
                              style: m.destructive
                                  ? TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error,
                                    )
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            const SizedBox(width: Gap.sm),
          ],
        ),
        // The save bar is part of the body, not a bottomNavigationBar, so the
        // keyboard pushes it up instead of covering it.
        body: Column(
          children: [
            Expanded(
              child: _withSectionNav(
                wide: wide,
                child: Form(
                  key: formKey,
                  onChanged: onChanged,
                  child: AbsorbPointer(
                    absorbing: saving,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: ContentWidth.form,
                        ),
                        // Not a ListView: fields scrolled out of view must still
                        // be built so the form can validate them.
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(
                            Gap.md,
                            Gap.md,
                            Gap.md,
                            Gap.xl,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (failure != null)
                                _RevealOnShow(child: FailureBanner(failure!)),
                              ...children,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (!wide)
              Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border(
                    top: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Gap.md,
                      vertical: Gap.sm,
                    ),
                    child: save,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _withSectionNav({required bool wide, required Widget child}) =>
      sections.isEmpty
      ? child
      : _SectionedBody(sections: sections, wide: wide, child: child);
}

/// One link of [AppFormScaffold.sections]: put [key] on the section it jumps
/// to (for example `FormSection(key: entry.key, ...)`). A form that rebuilds
/// its entries keeps the keys in its state and passes them in.
class FormNavEntry {
  FormNavEntry(this.label, {GlobalKey? key, this.count, this.hasError = false})
    : key = key ?? GlobalKey(debugLabel: label);
  final String label;
  final GlobalKey key;

  /// Shown after the label, for example the number of pictures.
  final int? count;

  /// Marks a section with an invalid or rejected field.
  final bool hasError;
}

class _SectionedBody extends StatefulWidget {
  const _SectionedBody({
    required this.sections,
    required this.wide,
    required this.child,
  });
  final List<FormNavEntry> sections;
  final bool wide;
  final Widget child;

  @override
  State<_SectionedBody> createState() => _SectionedBodyState();
}

class _SectionedBodyState extends State<_SectionedBody> {
  int _active = 0;

  /// The last section whose top has scrolled near the top of the view.
  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 && n.metrics.axis != Axis.vertical) return false;
    final view = context.findRenderObject() as RenderBox?;
    if (view == null) return false;
    final top = view.localToGlobal(Offset.zero).dy + 120;
    var active = 0;
    for (var i = 0; i < widget.sections.length; i++) {
      final box =
          widget.sections[i].key.currentContext?.findRenderObject()
              as RenderBox?;
      if (box == null || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy <= top) active = i;
    }
    if (n.metrics.pixels >= n.metrics.maxScrollExtent - 4) {
      active = widget.sections.length - 1;
    }
    if (active != _active) setState(() => _active = active);
    return false;
  }

  void _go(int i) {
    setState(() => _active = i);
    final c = widget.sections[i].key.currentContext;
    if (c != null) {
      Scrollable.ensureVisible(c, duration: Motion.normal, curve: Motion.curve);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    Widget label(FormNavEntry e) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(e.label, overflow: TextOverflow.ellipsis)),
        if (e.count != null) ...[
          const SizedBox(width: Gap.xs),
          Text('${e.count}', style: TextStyle(color: s.onSurfaceVariant)),
        ],
        if (e.hasError) ...[
          const SizedBox(width: Gap.xs),
          Icon(
            Icons.error_rounded,
            size: IconSizes.sm,
            color: s.error,
            semanticLabel: 'has errors',
          ),
        ],
      ],
    );
    final body = NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: widget.child,
    );
    if (widget.wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 220,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Gap.md, Gap.lg, 0, Gap.md),
              children: [
                for (var i = 0; i < widget.sections.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Material(
                      color: i == _active
                          ? s.secondaryContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(Radii.sm),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(Radii.sm),
                        onTap: () => _go(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Gap.md - 4,
                            vertical: Gap.sm + 2,
                          ),
                          child: DefaultTextStyle.merge(
                            style: t.textTheme.bodyMedium?.copyWith(
                              fontWeight: i == _active
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: i == _active
                                  ? s.onSecondaryContainer
                                  : s.onSurfaceVariant,
                            ),
                            child: label(widget.sections[i]),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: body),
        ],
      );
    }
    return Column(
      children: [
        Material(
          color: s.surface,
          child: SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: Gap.md,
                vertical: Gap.sm,
              ),
              children: [
                for (var i = 0; i < widget.sections.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: Gap.sm),
                    child: ChoiceChip(
                      label: label(widget.sections[i]),
                      selected: i == _active,
                      showCheckmark: false,
                      onSelected: (_) => _go(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(child: body),
      ],
    );
  }
}

/// Scrolls itself into view when it appears: a failed save must be seen even
/// when the user is at the bottom of a long form.
class _RevealOnShow extends StatefulWidget {
  const _RevealOnShow({required this.child});
  final Widget child;

  @override
  State<_RevealOnShow> createState() => _RevealOnShowState();
}

class _RevealOnShowState extends State<_RevealOnShow> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        duration: Motion.normal,
        curve: Motion.curve,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class FormMenuAction {
  const FormMenuAction(
    this.label,
    this.onSelected, {
    this.icon,
    this.destructive = false,
  });
  final String label;
  final VoidCallback onSelected;
  final IconData? icon;
  final bool destructive;
}

/// A titled card of fields. On wide screens fields flow in two columns;
/// wrap a field in [FormFull] to span both.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.children,
    this.title,
    this.description,
    this.columns = 2,
  });
  final String? title;
  final String? description;
  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Gap.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null) ...[
                Text(title!, style: t.textTheme.titleMedium),
                if (description != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      description!,
                      style: t.textTheme.bodySmall?.copyWith(
                        color: t.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                const SizedBox(height: Gap.md),
              ],
              LayoutBuilder(
                builder: (context, c) {
                  final cols = c.maxWidth >= 560 ? columns : 1;
                  final cell = (c.maxWidth - Gap.md * (cols - 1)) / cols;
                  return Wrap(
                    spacing: Gap.md,
                    runSpacing: Gap.sm + 4,
                    children: [
                      for (final w in children)
                        SizedBox(
                          width: w is FormFull ? c.maxWidth : cell,
                          child: w is FormFull ? w.child : w,
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Marks a [FormSection] child that spans every column.
class FormFull extends StatelessWidget {
  const FormFull(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => child;
}
