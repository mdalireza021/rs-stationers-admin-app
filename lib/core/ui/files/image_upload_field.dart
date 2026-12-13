import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../dialogs.dart';
import '../forms/field_shell.dart';

import '../../error/failures.dart';
import '../../files/domain/picked_file.dart';
import '../../files/domain/transfer_control.dart';
import '../../files/files_providers.dart';
import '../../result.dart';
import '../feedback.dart';
import '../tokens.dart';

/// Uploads [file] and returns its public URL.
typedef PictureUploader = Future<Result<String>> Function(
  PickedFile file,
  ProgressListener onProgress,
  Cancellation cancellation,
);

/// A picture input: preview, choose from the device, upload progress with
/// cancel, replace, remove, or paste a URL instead.
///
/// The field's value is a URL; [onChanged] gets the new one (null when
/// removed).
class ImageUploadField extends ConsumerStatefulWidget {
  const ImageUploadField({
    super.key,
    required this.label,
    required this.url,
    required this.onChanged,
    required this.upload,
    this.rule = FileRule.picture,
    this.enabled = true,
    this.errorText,
    this.onBusyChanged,
  });

  final String label;
  final String? url;
  final ValueChanged<String?> onChanged;
  final PictureUploader upload;
  final FileRule rule;
  final bool enabled;
  final String? errorText;

  /// True while an upload runs, so a form can hold back Save.
  final ValueChanged<bool>? onBusyChanged;

  @override
  ConsumerState<ImageUploadField> createState() => _ImageUploadFieldState();
}

class _ImageUploadFieldState extends ConsumerState<ImageUploadField> {
  Cancellation? _cancel;
  double? _progress;
  String? _fileName;
  String? _error;

  bool get _busy => _cancel != null;

  @override
  void dispose() {
    final running = _cancel;
    if (running != null) {
      running.cancel();
      final notify = widget.onBusyChanged;
      // The tree is locked while disposing.
      WidgetsBinding.instance.addPostFrameCallback((_) => notify?.call(false));
    }
    super.dispose();
  }

  void _setRunning(Cancellation? cancel) {
    final was = _busy;
    setState(() => _cancel = cancel);
    if (was != _busy) widget.onBusyChanged?.call(_busy);
  }

  Future<void> _pick() async {
    setState(() => _error = null);
    final PickedFile? file;
    try {
      file = await ref.read(filePickerServiceProvider).pick(widget.rule);
    } on Failure catch (f) {
      if (mounted) setState(() => _error = f.message);
      return;
    }
    if (file == null || !mounted) return;
    final cancel = Cancellation();
    _progress = 0;
    _fileName = file.name;
    _setRunning(cancel);
    final r = await widget.upload(file, (p) {
      if (mounted && !cancel.isCancelled) setState(() => _progress = p);
    }, cancel);
    if (!mounted || cancel.isCancelled) return;
    _setRunning(null);
    switch (r) {
      case Ok(:final value):
        widget.onChanged(value);
        AppToast.success(context, 'Picture uploaded');
      case Err(:final failure):
        setState(() => _error = failure.message);
    }
  }

  void _stop() {
    _cancel?.cancel();
    _setRunning(null);
  }

  Future<void> _pasteUrl() async {
    final v = await showAppDialog<String>(
      context: context,
      builder: (_) => _UrlDialog(initial: widget.url ?? ''),
    );
    if (v == null || !mounted) return;
    widget.onChanged(v.isEmpty ? null : v);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final url = widget.url;
    final error = _error ?? widget.errorText;
    final enabled = widget.enabled && !_busy;

    final preview = ClipRRect(
      borderRadius: BorderRadius.circular(Radii.sm),
      child: Container(
        width: 96,
        height: 96,
        color: s.surfaceContainerHigh,
        child: url == null || url.isEmpty
            ? Icon(Icons.image_outlined, size: 36, color: s.outline)
            : Image.network(
                url,
                fit: BoxFit.cover,
                semanticLabel: widget.label,
                errorBuilder: (_, _, _) =>
                    Icon(Icons.broken_image_outlined, color: s.outline),
                loadingBuilder: (_, child, p) => p == null
                    ? child
                    : const Center(
                        child: SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
              ),
      ),
    );

    return FieldShell(
      label: widget.label,
      child: InputDecorator(
        decoration: InputDecoration(
          error: error == null ? null : FieldMessage(error, error: true),
          helperText:
              '${widget.rule.label}, up to ${formatBytes(widget.rule.maxBytes)}',
          contentPadding: const EdgeInsets.all(Gap.sm + 4),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            preview,
            const SizedBox(width: Gap.md),
            Expanded(
              child: _busy
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Uploading ${_fileName ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: Gap.sm),
                        LinearProgressIndicator(
                          value: _progress,
                          borderRadius: BorderRadius.circular(Radii.pill),
                        ),
                        const SizedBox(height: Gap.xs),
                        Row(
                          children: [
                            Text(
                              _progress == null
                                  ? ''
                                  : '${(_progress! * 100).round()}%',
                              style: t.textTheme.bodySmall,
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: _stop,
                              child: const Text('Cancel'),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Wrap(
                      spacing: Gap.sm,
                      runSpacing: Gap.sm,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: enabled ? _pick : null,
                          icon: Icon(
                            url == null || url.isEmpty
                                ? Icons.upload_rounded
                                : Icons.swap_horiz_rounded,
                          ),
                          label: Text(
                            url == null || url.isEmpty ? 'Upload' : 'Replace',
                          ),
                        ),
                        TextButton.icon(
                          onPressed: enabled ? _pasteUrl : null,
                          icon: const Icon(Icons.link_rounded),
                          label: const Text('Use URL'),
                        ),
                        if (url != null && url.isNotEmpty)
                          TextButton.icon(
                            onPressed: enabled
                                ? () => widget.onChanged(null)
                                : null,
                            icon: const Icon(Icons.delete_outline_rounded),
                            label: const Text('Remove'),
                            style: TextButton.styleFrom(
                              foregroundColor: s.error,
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UrlDialog extends StatefulWidget {
  const _UrlDialog({required this.initial});
  final String initial;

  @override
  State<_UrlDialog> createState() => _UrlDialogState();
}

class _UrlDialogState extends State<_UrlDialog> {
  late final _url = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  void _use() {
    final text = _url.text.trim();
    final uri = Uri.tryParse(text);
    final ok =
        text.isEmpty ||
        (uri != null &&
            (uri.scheme == 'https' || uri.scheme == 'http') &&
            uri.host.isNotEmpty);
    if (!ok) {
      setState(() => _error = 'Enter a web address, like https://…');
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: 'Picture URL',
    subtitle: 'Link to a picture already on the web.',
    content: TextField(
      controller: _url,
      autofocus: true,
      autocorrect: false,
      keyboardType: TextInputType.url,
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(
        hintText: 'https://…',
        prefixIcon: const Icon(Icons.link_rounded, size: 20),
        error: _error == null ? null : FieldMessage(_error!, error: true),
      ),
      onSubmitted: (_) => _use(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _use, child: const Text('Use')),
    ],
  );
}
