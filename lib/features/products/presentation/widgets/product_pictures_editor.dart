import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/files/domain/file_services.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../../core/files/files_providers.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/forms/validators.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../pictures/domain/usecases/upload_picture.dart';
import '../../../pictures/presentation/providers/pictures_providers.dart';
import '../../domain/entities/product_detail.dart';

/// The next free picture id: ids are unique within a product and values and
/// variants refer to them, so existing ones never change.
int nextPictureId(Iterable<ProductPicture> pictures) =>
    pictures.fold(0, (m, p) => p.pictureId > m ? p.pictureId : m) + 1;

/// [pictures] with [from] moved to [to], numbered in their new order.
List<ProductPicture> movePicture(
  List<ProductPicture> pictures,
  int from,
  int to,
) {
  final list = [...pictures];
  final p = list.removeAt(from);
  list.insert(to.clamp(0, list.length), p);
  return [
    for (var i = 0; i < list.length; i++) list[i].copyWith(displayOrder: i),
  ];
}

/// Edits a product's pictures: upload several at once, reorder (drag, or the
/// arrow buttons), set alt text, remove. The first picture is the main one.
class ProductPicturesEditor extends ConsumerStatefulWidget {
  const ProductPicturesEditor({
    super.key,
    required this.pictures,
    required this.onChanged,
    required this.onRemove,
    this.onBusyChanged,
    this.enabled = true,
  });

  /// In display order.
  final List<ProductPicture> pictures;
  final ValueChanged<List<ProductPicture>> onChanged;

  /// Asked to remove a picture; the owner may confirm and clear references.
  final ValueChanged<ProductPicture> onRemove;
  final ValueChanged<bool>? onBusyChanged;
  final bool enabled;

  @override
  ConsumerState<ProductPicturesEditor> createState() =>
      _ProductPicturesEditorState();
}

class _Upload {
  _Upload(this.file);
  final PickedFile file;
  final cancel = Cancellation();
  double? progress;
  String? error;
}

class _ProductPicturesEditorState extends ConsumerState<ProductPicturesEditor> {
  final List<_Upload> _uploads = [];
  bool _running = false;

  bool get _busy => _uploads.any((u) => u.error == null);

  @override
  void dispose() {
    for (final u in _uploads) {
      u.cancel.cancel();
    }
    if (_running) {
      final notify = widget.onBusyChanged;
      WidgetsBinding.instance.addPostFrameCallback((_) => notify?.call(false));
    }
    super.dispose();
  }

  Future<void> _pick() async {
    final PickedFiles picked;
    try {
      picked = await ref
          .read(filePickerServiceProvider)
          .pickMany(FileRule.picture);
    } on Failure catch (f) {
      if (mounted) AppToast.error(context, f.message);
      return;
    }
    if (!mounted) return;
    if (picked.rejected.isNotEmpty) {
      AppToast.error(context, 'Left out: ${picked.rejected.join('; ')}');
    }
    if (picked.files.isEmpty) return;
    setState(() => _uploads.addAll(picked.files.map(_Upload.new)));
    _drain();
  }

  /// Uploads waiting files one at a time, in the order chosen.
  Future<void> _drain() async {
    if (_running) return;
    _running = true;
    widget.onBusyChanged?.call(true);
    final recent = ref.read(recentUploadsProvider.notifier);
    while (mounted) {
      final next = _uploads
          .where((u) => u.error == null && u.progress == null)
          .firstOrNull;
      if (next == null) break;
      setState(() => next.progress = 0);
      final r = await ref.read(uploadPictureUseCaseProvider)(
        UploadPictureParams(
          next.file,
          cancellation: next.cancel,
          onProgress: (p) {
            if (mounted && !next.cancel.isCancelled) {
              setState(() => next.progress = p);
            }
          },
        ),
      );
      if (!mounted) return;
      if (next.cancel.isCancelled) continue;
      switch (r) {
        case Ok(:final value):
          recent.add(value);
          final list = widget.pictures;
          setState(() => _uploads.remove(next));
          widget.onChanged([
            ...list,
            ProductPicture(
              pictureId: nextPictureId(list),
              imageUrl: value.imageUrl,
              thumbImageUrl: value.thumbImageUrl,
              fullSizeImageUrl: value.fullSizeImageUrl,
              displayOrder: list.length,
            ),
          ]);
        case Err(:final failure):
          setState(() => next.error = failure.message);
      }
    }
    _running = false;
    if (mounted) widget.onBusyChanged?.call(false);
  }

  void _cancel(_Upload u) {
    u.cancel.cancel();
    setState(() => _uploads.remove(u));
  }

  Future<void> _addUrl() async {
    final url = await showDialog<String>(
      context: context,
      builder: (_) => const _UrlDialog(),
    );
    if (url == null || url.isEmpty) return;
    final list = widget.pictures;
    widget.onChanged([
      ...list,
      ProductPicture(
        pictureId: nextPictureId(list),
        imageUrl: url,
        displayOrder: list.length,
      ),
    ]);
  }

  Future<void> _edit(int i) async {
    final p = widget.pictures[i];
    final r = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _DetailsDialog(picture: p),
    );
    if (r == null) return;
    final list = [...widget.pictures];
    list[i] = p.copyWith(title: r.$1, alternateText: r.$2);
    widget.onChanged(list);
  }

  void _move(int from, int to) {
    if (to < 0 || to >= widget.pictures.length || from == to) return;
    widget.onChanged(movePicture(widget.pictures, from, to));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final enabled = widget.enabled;
    final pics = widget.pictures;
    final touch = !Breakpoints.isWide(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: s.primaryContainer.withValues(alpha: .35),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
            side: BorderSide(color: s.primary.withValues(alpha: .5)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.md),
            onTap: enabled ? _pick : null,
            child: Padding(
              padding: const EdgeInsets.all(Gap.lg),
              child: Column(
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    color: s.primary,
                    size: 32,
                  ),
                  const SizedBox(height: Gap.sm),
                  Text(
                    'Add pictures',
                    style: t.textTheme.titleSmall?.copyWith(color: s.primary),
                  ),
                  const SizedBox(height: Gap.xs),
                  Text(
                    'Choose several at once. ${FileRule.picture.label}, up to 4 MB each.',
                    style: t.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: enabled ? _addUrl : null,
            icon: const Icon(Icons.link_rounded),
            label: const Text('Add from a URL'),
          ),
        ),
        if (pics.isEmpty && _uploads.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.sm),
            child: Text(
              'No pictures yet. The first one you add becomes the main picture.',
              style: t.textTheme.bodySmall,
            ),
          )
        else ...[
          Text(
            touch
                ? 'Touch and hold to drag a picture. The first is the main picture.'
                : 'Drag to reorder. The first is the main picture.',
            style: t.textTheme.bodySmall,
          ),
          const SizedBox(height: Gap.sm),
          LayoutBuilder(
            builder: (context, c) {
              final perRow = (c.maxWidth / 176).floor().clamp(2, 6);
              final w = (c.maxWidth - Gap.md * (perRow - 1)) / perRow;
              return Wrap(
                spacing: Gap.md,
                runSpacing: Gap.md,
                children: [
                  for (var i = 0; i < pics.length; i++)
                    SizedBox(
                      key: ValueKey('pic-${pics[i].pictureId}'),
                      width: w,
                      child: _DraggableTile(
                        index: i,
                        touch: touch,
                        enabled: enabled,
                        onDrop: (from) => _move(from, i),
                        child: _PictureTile(
                          picture: pics[i],
                          main: i == 0,
                          enabled: enabled,
                          first: i == 0,
                          last: i == pics.length - 1,
                          onEdit: () => _edit(i),
                          onEarlier: () => _move(i, i - 1),
                          onLater: () => _move(i, i + 1),
                          onRemove: () => widget.onRemove(pics[i]),
                        ),
                      ),
                    ),
                  for (final u in _uploads)
                    SizedBox(
                      width: w,
                      child: _UploadTile(upload: u, onCancel: () => _cancel(u)),
                    ),
                ],
              );
            },
          ),
          if (_busy)
            Padding(
              padding: const EdgeInsets.only(top: Gap.sm),
              child: Text(
                'Save waits until the uploads finish.',
                style: t.textTheme.bodySmall,
              ),
            ),
        ],
      ],
    );
  }
}

class _DraggableTile extends StatelessWidget {
  const _DraggableTile({
    required this.index,
    required this.touch,
    required this.enabled,
    required this.onDrop,
    required this.child,
  });
  final int index;
  final bool touch;
  final bool enabled;
  final ValueChanged<int> onDrop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return DragTarget<int>(
      onWillAcceptWithDetails: (d) => d.data != index,
      onAcceptWithDetails: (d) => onDrop(d.data),
      builder: (context, candidates, _) {
        final hovering = candidates.isNotEmpty;
        final tile = AnimatedContainer(
          duration: Motion.fast,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.md),
            border: Border.all(
              color: hovering ? s.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: child,
        );
        if (!enabled) return tile;
        final feedback = Material(
          elevation: Elevations.high,
          borderRadius: BorderRadius.circular(Radii.md),
          child: SizedBox(
            width: 160,
            child: Opacity(opacity: .9, child: child),
          ),
        );
        final ghost = Opacity(opacity: .35, child: tile);
        return touch
            ? LongPressDraggable<int>(
                data: index,
                feedback: feedback,
                childWhenDragging: ghost,
                child: tile,
              )
            : Draggable<int>(
                data: index,
                feedback: feedback,
                childWhenDragging: ghost,
                child: tile,
              );
      },
    );
  }
}

class _PictureTile extends StatelessWidget {
  const _PictureTile({
    required this.picture,
    required this.main,
    required this.enabled,
    required this.first,
    required this.last,
    required this.onEdit,
    required this.onEarlier,
    required this.onLater,
    required this.onRemove,
  });
  final ProductPicture picture;
  final bool main;
  final bool enabled;
  final bool first;
  final bool last;
  final VoidCallback onEdit;
  final VoidCallback onEarlier;
  final VoidCallback onLater;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final alt = picture.alternateText ?? picture.title;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: enabled ? onEdit : null,
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    picture.previewUrl,
                    fit: BoxFit.cover,
                    semanticLabel: alt,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: s.surfaceContainerHigh,
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: s.outline,
                      ),
                    ),
                  ),
                  if (main)
                    Positioned(
                      right: Gap.sm,
                      top: Gap.sm,
                      child: StatusBadge('Main', tone: BadgeTone.info),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.sm, Gap.xs, Gap.xs, Gap.xs),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    alt == null || alt.isEmpty ? 'No alt text' : alt,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.textTheme.bodySmall?.copyWith(
                      color: alt == null || alt.isEmpty ? s.error : null,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Move earlier',
                  onPressed: enabled && !first ? onEarlier : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Move later',
                  onPressed: enabled && !last ? onLater : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Remove picture',
                  color: s.error,
                  onPressed: enabled ? onRemove : null,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UploadTile extends StatelessWidget {
  const _UploadTile({required this.upload, required this.onCancel});
  final _Upload upload;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final p = upload.progress;
    final error = upload.error;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(Gap.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 4 / 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radii.sm),
                child: Image.memory(
                  upload.file.bytes,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      ColoredBox(color: s.surfaceContainerHigh),
                ),
              ),
            ),
            const SizedBox(height: Gap.xs),
            Text(
              upload.file.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.textTheme.bodySmall,
            ),
            const SizedBox(height: Gap.xs),
            if (error != null)
              Text(
                error,
                style: t.textTheme.bodySmall?.copyWith(color: s.error),
              )
            else
              LinearProgressIndicator(value: p == null || p == 0 ? null : p),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onCancel,
                child: Text(
                  error != null ? 'Dismiss' : (p == null ? 'Remove' : 'Cancel'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailsDialog extends StatefulWidget {
  const _DetailsDialog({required this.picture});
  final ProductPicture picture;

  @override
  State<_DetailsDialog> createState() => _DetailsDialogState();
}

class _DetailsDialogState extends State<_DetailsDialog> {
  late final _title = TextEditingController(text: widget.picture.title ?? '');
  late final _alt = TextEditingController(
    text: widget.picture.alternateText ?? '',
  );

  @override
  void dispose() {
    _title.dispose();
    _alt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Picture details'),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Radii.sm),
            child: Image.network(
              widget.picture.imageUrl,
              height: 160,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox(height: 160),
            ),
          ),
          const SizedBox(height: Gap.md),
          TextField(
            controller: _alt,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Alt text',
              helperText: 'Describes the picture for screen readers and search',
            ),
          ),
          const SizedBox(height: Gap.md),
          TextField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () =>
            Navigator.pop(context, (_title.text.trim(), _alt.text.trim())),
        child: const Text('Done'),
      ),
    ],
  );
}

class _UrlDialog extends StatefulWidget {
  const _UrlDialog();

  @override
  State<_UrlDialog> createState() => _UrlDialogState();
}

class _UrlDialogState extends State<_UrlDialog> {
  final _key = GlobalKey<FormState>();
  final _url = TextEditingController();

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add a picture from a URL'),
    content: SizedBox(
      width: 420,
      child: Form(
        key: _key,
        child: TextFormField(
          controller: _url,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'Picture URL'),
          validator: Validators.compose([
            Validators.required,
            Validators.url(),
          ]),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (_key.currentState!.validate()) {
            Navigator.pop(context, _url.text.trim());
          }
        },
        child: const Text('Add'),
      ),
    ],
  );
}
