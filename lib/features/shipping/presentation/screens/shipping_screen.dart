import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/shipping_method.dart';
import '../providers/shipping_providers.dart';
import '../widgets/shipping_method_dialog.dart';

/// Shipping methods. Tap one to set where it delivers and what it charges.
class ShippingScreen extends ConsumerWidget {
  const ShippingScreen({super.key});

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    ShippingMethod m,
  ) async {
    if (!await confirmDialog(
      context,
      title: 'Delete ${m.name}?',
      message:
          'Deletes the method and all its delivery charges. Customers can no '
          'longer choose it. This cannot be undone.',
      confirm: 'Delete',
      destructive: true,
    )) {
      return;
    }
    final r = await ref.read(deleteShippingMethodUseCaseProvider)(
      m.shippingMethodId,
    );
    if (!context.mounted) return;
    ref.invalidate(shippingListProvider);
    switch (r) {
      case Ok():
        AppToast.success(context, '${m.name} deleted');
      case Err(:final failure):
        AppToast.failure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(shippingListProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final m = await showShippingMethodDialog(context);
          if (m != null && context.mounted) {
            context.push('/shipping/${m.shippingMethodId}');
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Add method'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.list),
          child: async.when(
            loading: () => const ListSkeleton(),
            error: (e, _) => ErrorState(
              error: e,
              onRetry: () => ref.invalidate(shippingListProvider),
            ),
            data: (methods) => methods.isEmpty
                ? const EmptyState(
                    message:
                        'No shipping methods yet. Add one, then set its '
                        'delivery charges.',
                    icon: Icons.local_shipping_outlined,
                  )
                : RefreshIndicator(
                    onRefresh: () => ref.refresh(shippingListProvider.future),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        Gap.md,
                        Gap.md,
                        Gap.md,
                        96,
                      ),
                      itemCount: methods.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: Gap.sm),
                      itemBuilder: (context, i) {
                        final m = methods[i];
                        return ListCard(
                          title: m.name,
                          subtitle: m.description,
                          onTap: () =>
                              context.push('/shipping/${m.shippingMethodId}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StatusBadge(
                                m.active ? 'Active' : 'Inactive',
                                tone: m.active
                                    ? BadgeTone.success
                                    : BadgeTone.neutral,
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'More',
                                onSelected: (v) => v == 'edit'
                                    ? showShippingMethodDialog(
                                        context,
                                        method: m,
                                      )
                                    : _delete(context, ref, m),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
