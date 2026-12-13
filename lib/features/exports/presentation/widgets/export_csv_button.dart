import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/ui/files/download_button.dart';
import '../../../../core/ui/tokens.dart';
import '../../domain/entities/export_target.dart';
import '../../domain/usecases/export_csv.dart';
import '../providers/exports_providers.dart';

/// Exports what the list shows (its search and filters) as a CSV file.
class ExportCsvButton extends ConsumerWidget {
  const ExportCsvButton({
    super.key,
    required this.target,
    required this.params,
  });
  final ExportTarget target;

  /// Read when pressed, so the latest search and filters are used.
  final ListParams Function() params;

  @override
  Widget build(BuildContext context, WidgetRef ref) => DownloadButton(
    label: 'Export CSV',
    compact: !Breakpoints.isWide(context),
    tooltip:
        'Rows matching the search and filters, up to ${ExportTarget.maxRows ~/ 1000}k',
    download: (onProgress) => ref.read(exportCsvUseCaseProvider)(
      ExportCsvParams(target, params(), onProgress: onProgress),
    ),
  );
}
