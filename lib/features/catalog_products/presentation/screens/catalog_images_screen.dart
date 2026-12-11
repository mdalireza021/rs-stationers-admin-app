import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/files_providers.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/run_action.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../pictures/domain/usecases/upload_picture.dart';
import '../../../pictures/presentation/providers/pictures_providers.dart';
import '../../domain/entities/catalog_product.dart';
import '../providers/catalog_products_providers.dart';

/// The pictures of a product or of one variant. Changes are saved at once.
class CatalogImagesScreen extends ConsumerStatefulWidget {
  const CatalogImagesScreen({super.key, required this.owner});
  final ImageOwner owner;

  @override
  ConsumerState<CatalogImagesScreen> createState() =>
      _CatalogImagesScreenState();
}

class _CatalogImagesScreenState extends ConsumerState<CatalogImagesScreen> {
  bool _busy = false;

  Future<void> _change(
    Future<Result<List<CatalogImage>>> Function() action,
    String success,
  ) async {
    await runAction(context, action(), success: success);
    if (mounted) ref.invalidate(catalogImagesProvider(widget.owner));
  }

  Future<void> _add(int count) async {
    setState(() => _busy = true);
    try {
      final picked = await ref
          .read(filePickerServiceProvider)
          .pickMany(FileRule.picture);
      if (!mounted) return;
      if (picked.rejected.isNotEmpty) {
        AppToast.error(context, picked.rejected.join('\n'));
      }
      final repo = ref.read(catalogProductsRepositoryProvider);
      final upload = ref.read(uploadPictureUseCaseProvider);
      var order = count;
      for (final file in picked.files) {
        final r = await upload(UploadPictureParams(file));
        if (!mounted) return;
        switch (r) {
          case Err(:final failure):
            AppToast.error(context, '${file.name}: ${failure.message}');
          case Ok(:final value):
            await _change(
              () => repo.saveImage(
                widget.owner,
                CatalogImage(
                  url: value.imageUrl,
                  thumbUrl: value.thumbImageUrl,
                  fullSizeUrl: value.fullSizeImageUrl,
                  displayOrder: order,
                ),
              ),
              'Picture added',
            );
            order++;
        }
        if (!mounted) return;
      }
    } on Failure catch (f) {
      if (mounted) AppToast.error(context, f.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _makePrimary(CatalogImage i) => _change(
    () => ref
        .read(catalogProductsRepositoryProvider)
        .saveImage(
          widget.owner,
          CatalogImage(
            id: i.id,
            url: i.url,
            thumbUrl: i.thumbUrl,
            fullSizeUrl: i.fullSizeUrl,
            altText: i.altText,
            title: i.title,
            displayOrder: i.displayOrder,
            isPrimary: true,
          ),
        ),
    'Primary picture changed',
  );

  Future<void> _delete(CatalogImage i) async {
    if (!await confirmDialog(
      context,
      title: 'Delete picture',
      message: 'This picture will be removed.',
      confirm: 'Delete',
      destructive: true,
    )) {
      return;
    }
    if (!mounted) return;
    await _change(
      () => ref
          .read(catalogProductsRepositoryProvider)
          .deleteImage(widget.owner, i.id!),
      'Picture deleted',
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = catalogImagesProvider(widget.owner);
    final async = ref.watch(provider);
    final images = async.valueOrNull;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pictures'),
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      floatingActionButton: images == null
          ? null
          : FloatingActionButton.extended(
              onPressed: _busy ? null : () => _add(images.length),
              icon: const Icon(Icons.upload_rounded),
              label: const Text('Add pictures'),
            ),
      body: async.when(
        skipLoadingOnReload: true,
        loading: () => const ListSkeleton(),
        error: (e, _) =>
            ErrorState(error: e, onRetry: () => ref.invalidate(provider)),
        data: (list) => list.isEmpty
            ? const EmptyState(message: 'No pictures yet')
            : ListView(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 96),
                children: [
                  for (final i in list)
                    ListCard(
                      leading: Image.network(
                        i.thumbUrl ?? i.url,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.broken_image_outlined),
                      ),
                      title: i.isPrimary ? 'Primary' : 'Picture',
                      subtitle:
                          i.altText ??
                          (i.isPrimary ? null : 'Tap to make primary'),
                      onTap: i.isPrimary ? null : () => _makePrimary(i),
                      trailing: IconButton(
                        tooltip: 'Delete picture',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () => _delete(i),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
