import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/directory_import_result.dart';
import '../providers/directory_providers.dart';

/// Adds districts and areas from a `District,Area` CSV: pick, dry run,
/// confirm, import.
class DirectoryImportScreen extends ConsumerWidget {
  const DirectoryImportScreen({super.key});

  static const _conflict =
      'Someone changed the directory during the import. Nothing was saved. '
      'Run it again.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(directoryImportControllerProvider);
    final ctrl = ref.read(directoryImportControllerProvider.notifier);

    ref.listen(directoryImportControllerProvider, (prev, next) {
      if (prev?.phase != ImportPhase.done && next.phase == ImportPhase.done) {
        invalidateDirectory(ref);
        AppToast.success(context, 'Directory imported');
      }
    });

    void back() => context.canPop() ? context.pop() : context.go('/directory');

    Future<void> confirm(DirectoryImportResult p) async {
      final ok = await confirmDialog(
        context,
        title:
            'Import ${_plural(p.districtsAdded, 'district')} and '
            '${_plural(p.areasAdded, 'area')}?',
        message: [
          'New places are published straight away. Nothing that exists is '
              'renamed, hidden or deleted.',
          if (p.areasAdded > 0)
            'A district with a published area requires customers to pick an '
                'area at checkout. Saved addresses in a district that gets its '
                'first areas must be edited before they can be used again.',
        ].join('\n\n'),
        confirm: 'Import',
        icon: Icons.upload_file_rounded,
      );
      if (ok) await ctrl.confirm();
    }

    final failure = switch (st.failure) {
      ConflictFailure() => const ConflictFailure(_conflict),
      final f => f,
    };
    // Retrying only helps when the file itself was not the problem.
    final canRetry =
        st.file != null &&
        failure is! ValidationFailure &&
        failure is! PayloadTooLargeFailure &&
        failure is! FileRejectedFailure;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: st.busy ? null : back),
        title: const Text('Import districts & areas'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Gap.md),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: ContentWidth.detail,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (st.phase == ImportPhase.pick ||
                        st.phase == ImportPhase.failed)
                      const _FormatHelp(),
                    if (st.file != null)
                      _FileTile(
                        name: st.file!.name,
                        size: st.file!.size,
                        onChange: st.busy ? null : ctrl.pick,
                      ),
                    const SizedBox(height: Gap.md),
                    ...switch (st.phase) {
                      ImportPhase.pick => [
                        FilledButton.icon(
                          onPressed: ctrl.pick,
                          icon: const Icon(Icons.file_open_rounded),
                          label: const Text('Choose CSV file'),
                        ),
                      ],
                      ImportPhase.checking || ImportPhase.importing => [
                        _Progress(
                          label: st.phase == ImportPhase.checking
                              ? 'Checking the file…'
                              : 'Importing…',
                          value: st.progress,
                        ),
                      ],
                      ImportPhase.preview => [
                        Text(
                          'This file would add:',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: Gap.sm),
                        _Counts(st.preview!),
                        const SizedBox(height: Gap.md),
                        if (st.preview!.addsNothing)
                          const Padding(
                            padding: EdgeInsets.only(bottom: Gap.md),
                            child: Text(
                              'Everything in this file is already in the '
                              'directory. There is nothing to import.',
                            ),
                          ),
                        FilledButton.icon(
                          onPressed: st.preview!.addsNothing
                              ? null
                              : () => confirm(st.preview!),
                          icon: const Icon(Icons.upload_file_rounded),
                          label: const Text('Import'),
                        ),
                      ],
                      ImportPhase.failed => [
                        FailureBanner(failure!),
                        Wrap(
                          spacing: Gap.sm,
                          runSpacing: Gap.sm,
                          children: [
                            if (canRetry)
                              FilledButton.icon(
                                onPressed: ctrl.check,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Try again'),
                              ),
                            OutlinedButton.icon(
                              onPressed: ctrl.pick,
                              icon: const Icon(Icons.file_open_rounded),
                              label: const Text('Choose another file'),
                            ),
                          ],
                        ),
                      ],
                      ImportPhase.done => [
                        Text(
                          'Imported',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: Gap.sm),
                        _Counts(st.result!),
                        if (st.result!.newDistricts.isNotEmpty) ...[
                          const SizedBox(height: Gap.md),
                          const _ShippingReminder(),
                        ],
                        const SizedBox(height: Gap.md),
                        Wrap(
                          spacing: Gap.sm,
                          runSpacing: Gap.sm,
                          children: [
                            FilledButton(
                              onPressed: back,
                              child: const Text('Back to districts'),
                            ),
                            OutlinedButton(
                              onPressed: () {
                                ctrl.reset();
                                ctrl.pick();
                              },
                              child: const Text('Import another file'),
                            ),
                          ],
                        ),
                      ],
                    },
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _plural(int n, String noun) => '$n $noun${n == 1 ? '' : 's'}';

class _FormatHelp extends StatelessWidget {
  const _FormatHelp();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('The file', style: text.titleSmall),
            const SizedBox(height: Gap.sm),
            const Text(
              'A CSV with the headings District,Area and one area a row. '
              'Leave Area empty to add a district only. In Excel, save as '
              '"CSV UTF-8". At most 5,000 rows and 1 MB.',
            ),
            const SizedBox(height: Gap.sm),
            const Text(
              'Names match ignoring capital letters, so places that exist are '
              'skipped. Nothing is renamed, hidden or deleted, and new places '
              'are published. You see what would be added before anything is '
              'saved.',
            ),
          ],
        ),
      ),
    );
  }
}

class _FileTile extends StatelessWidget {
  const _FileTile({required this.name, required this.size, this.onChange});
  final String name;
  final int size;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.description_outlined),
      title: Text(name, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        size < 1024 ? '$size bytes' : '${(size / 1024).toStringAsFixed(1)} KB',
      ),
      trailing: TextButton(onPressed: onChange, child: const Text('Change')),
    ),
  );
}

class _Progress extends StatelessWidget {
  const _Progress({required this.label, this.value});
  final String label;
  final double? value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label),
      const SizedBox(height: Gap.sm),
      // The server works after the upload ends, so show it as indeterminate.
      LinearProgressIndicator(
        value: value == null || value! >= 1 ? null : value,
      ),
    ],
  );
}

class _Counts extends StatelessWidget {
  const _Counts(this.r);
  final DirectoryImportResult r;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget row(String label, int n) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text('$n', style: text.titleSmall),
        ],
      ),
    );
    const shown = 30;
    final names = r.newDistricts;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            row('Rows in the file', r.totalRows),
            row('Districts', r.districtsAdded),
            row('Areas', r.areasAdded),
            row('Rows skipped (already there)', r.rowsSkipped),
            if (names.isNotEmpty) ...[
              const SizedBox(height: Gap.md),
              Text('New districts', style: text.titleSmall),
              const SizedBox(height: Gap.sm),
              Wrap(
                spacing: Gap.xs,
                runSpacing: Gap.xs,
                children: [
                  for (final n in names.take(shown))
                    Chip(label: Text(n), visualDensity: VisualDensity.compact),
                  if (names.length > shown)
                    Chip(
                      label: Text('and ${names.length - shown} more'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ShippingReminder extends StatelessWidget {
  const _ShippingReminder();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(Gap.md),
      decoration: BoxDecoration(
        color: s.tertiaryContainer,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.local_shipping_outlined, color: s.onTertiaryContainer),
          const SizedBox(width: Gap.sm + 4),
          Expanded(
            child: Text(
              'Check shipping rates for the new districts: a shipping method '
              'with no default rate does not deliver to a district without its '
              'own rate.',
              style: TextStyle(color: s.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
