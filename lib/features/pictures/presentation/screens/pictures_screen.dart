import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/uploaded_picture.dart';
import '../providers/pictures_providers.dart';
import '../widgets/picture_field.dart';

/// Upload a picture and copy its URLs, for screens that take a picture URL.
class PicturesScreen extends ConsumerStatefulWidget {
  const PicturesScreen({super.key});

  @override
  ConsumerState<PicturesScreen> createState() => _PicturesScreenState();
}

class _PicturesScreenState extends ConsumerState<PicturesScreen> {
  String? _last;

  @override
  Widget build(BuildContext context) {
    final recent = ref.watch(recentUploadsProvider);
    final t = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ContentWidth.form),
        child: ListView(
          padding: const EdgeInsets.all(Gap.md),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Gap.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Upload a picture', style: t.textTheme.titleMedium),
                    const SizedBox(height: Gap.xs),
                    Text(
                      'Stored in the picture library. Copy a URL into a slider, '
                      'topic or anywhere that takes a picture URL. Category and '
                      'brand editors upload directly.',
                      style: t.textTheme.bodySmall?.copyWith(
                        color: t.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: Gap.md),
                    PictureField(
                      label: 'New picture',
                      url: _last,
                      onChanged: (u) => setState(() => _last = u),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Gap.lg),
            Text(
              'Uploaded this session',
              style: t.textTheme.titleSmall?.copyWith(
                color: t.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: Gap.sm),
            if (recent.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Gap.xl),
                child: EmptyState(
                  icon: Icons.photo_library_outlined,
                  message: 'Pictures you upload appear here.',
                ),
              )
            else
              for (final p in recent) ...[
                _UploadTile(picture: p),
                const SizedBox(height: Gap.sm),
              ],
          ],
        ),
      ),
    );
  }
}

class _UploadTile extends StatelessWidget {
  const _UploadTile({required this.picture});
  final UploadedPicture picture;

  Future<void> _copy(BuildContext context, String label, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) AppToast.success(context, '$label URL copied');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(Gap.sm + 4),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.sm),
              child: Image.network(
                picture.thumbImageUrl,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.square(
                  dimension: 64,
                  child: Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    picture.publicId.split('/').last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.textTheme.titleSmall,
                  ),
                  Text(
                    '${picture.width} × ${picture.height} · ${formatBytes(picture.size)}',
                    style: t.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Copy URL',
              icon: const Icon(Icons.copy_rounded),
              onSelected: (k) => switch (k) {
                'thumb' => _copy(context, 'Thumbnail', picture.thumbImageUrl),
                'full' => _copy(context, 'Full size', picture.fullSizeImageUrl),
                _ => _copy(context, 'Picture', picture.imageUrl),
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'image', child: Text('Copy 600 px URL')),
                PopupMenuItem(
                  value: 'thumb',
                  child: Text('Copy thumbnail URL'),
                ),
                PopupMenuItem(value: 'full', child: Text('Copy full-size URL')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
