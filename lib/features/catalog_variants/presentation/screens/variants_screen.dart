import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_groups/presentation/screens/catalog_groups_screen.dart';
import '../../../catalog_products/domain/entities/catalog_product.dart';
import '../../../catalog_products/presentation/providers/catalog_products_providers.dart';
import '../providers/variants_providers.dart';

class VariantsScreen extends ConsumerWidget {
  const VariantsScreen({super.key, required this.productId});
  final int productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(variantsProvider(productId));
    final variable =
        ref.watch(catalogProductProvider(productId)).valueOrNull?.type ==
        ProductType.variable;
    Future<void> open(String path) async {
      await context.push('/products/$productId/variants/$path');
      ref.invalidate(variantsProvider(productId));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Variants'),
        actions: [
          if (variable) ...[
            TextButton(
              onPressed: () => open('axes'),
              child: const Text('Axes'),
            ),
            TextButton(
              onPressed: () => open('generate'),
              child: const Text('Generate'),
            ),
          ],
        ],
      ),
      // A simple product has one; offered again only if it was deleted.
      floatingActionButton: variable || (async.valueOrNull?.isEmpty ?? false)
          ? FloatingActionButton.extended(
              onPressed: () => open('new'),
              icon: const Icon(Icons.add),
              label: const Text('Add variant'),
            )
          : null,
      body: async.when(
        skipLoadingOnReload: true,
        loading: () => const ListSkeleton(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(variantsProvider(productId)),
        ),
        data: (list) => list.isEmpty
            ? const EmptyState(
                message: 'No variants yet. Choose the axes, then generate.',
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 96),
                children: [
                  for (final v in list)
                    ListCard(
                      title: v.title,
                      subtitle: [v.sku, if (v.isDefault) 'Default'].join(' · '),
                      trailing: activeBadge(v.active),
                      onTap: () => open('${v.id}'),
                    ),
                ],
              ),
      ),
    );
  }
}
