import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../files/domain/exported_file.dart';
import '../../files/files_providers.dart';
import '../../files/domain/transfer_control.dart';
import '../../result.dart';
import '../feedback.dart';
import '../tokens.dart';

/// Fetches a file with progress, then hands it to the share sheet.
class DownloadButton extends ConsumerStatefulWidget {
  const DownloadButton({
    super.key,
    required this.label,
    required this.download,
    this.icon = Icons.download_rounded,
    this.tooltip,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final String? tooltip;

  /// An icon button rather than a labelled one (phones).
  final bool compact;
  final Future<Result<ExportedFile>> Function(ProgressListener onProgress)
  download;

  @override
  ConsumerState<DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends ConsumerState<DownloadButton> {
  bool _busy = false;
  double? _progress;

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _progress = null;
    });
    final r = await widget.download((p) {
      if (mounted) setState(() => _progress = p);
    });
    if (!mounted) return;
    switch (r) {
      case Ok(:final value):
        try {
          final sent = await ref
              .read(fileSaverProvider)
              .export(value.bytes, value.name, value.mimeType);
          if (!mounted) return;
          setState(() => _busy = false);
          sent
              ? AppToast.success(context, 'Exported ${value.name}')
              : AppToast.info(context, 'Export cancelled. Nothing was kept.');
        } catch (_) {
          if (!mounted) return;
          setState(() => _busy = false);
          AppToast.error(context, 'Could not export the file on this device.');
        }
      case Err(:final failure):
        setState(() => _busy = false);
        AppToast.error(
          context,
          failure.details.isEmpty
              ? failure.message
              : '${failure.message} ${failure.details.join(' ')}',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final spinner = SizedBox.square(
      dimension: 18,
      child: CircularProgressIndicator(strokeWidth: 2, value: _progress),
    );
    if (widget.compact) {
      return IconButton(
        tooltip: widget.tooltip ?? widget.label,
        onPressed: _busy ? null : _run,
        icon: _busy ? spinner : Icon(widget.icon),
      );
    }
    return Tooltip(
      message: widget.tooltip ?? '',
      child: OutlinedButton.icon(
        onPressed: _busy ? null : _run,
        icon: _busy ? spinner : Icon(widget.icon, size: IconSizes.md),
        label: Text(widget.label),
      ),
    );
  }
}
