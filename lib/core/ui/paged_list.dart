import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/paged.dart';
import '../error/failures.dart';
import 'tokens.dart';
import 'widgets.dart';

/// What the list screen shows for the current page of results.
class PagedState<T> {
  const PagedState({
    required this.items,
    required this.page,
    required this.hasMore,
    required this.totalCount,
    this.loadingMore = false,
    this.moreError,
  });

  final List<T> items;
  final int page;
  final bool hasMore;
  final int totalCount;
  final bool loadingMore;
  final Object? moreError;

  PagedState<T> copyWith({
    bool? loadingMore,
    Object? moreError,
    bool clearError = false,
  }) => PagedState(
    items: items,
    page: page,
    hasMore: hasMore,
    totalCount: totalCount,
    loadingMore: loadingMore ?? this.loadingMore,
    moreError: clearError ? null : (moreError ?? this.moreError),
  );
}

/// Base notifier for every paged admin list: search, filters, refresh, load more.
abstract class PagedController<T> extends AsyncNotifier<PagedState<T>> {
  /// Calls the use case. Throws a [Failure] on error.
  Future<Paged<T>> fetch(ListParams params);

  /// Filters applied before the user touches anything.
  Map<String, String> get initialFilters => const {};

  String _query = '';
  Map<String, String> _filters = {};

  /// Bumped whenever the list restarts (refresh, search, filter) so a slow
  /// response for an older request cannot overwrite a newer one.
  int _epoch = 0;

  String get query => _query;
  Map<String, String> get filters => _filters;

  @override
  Future<PagedState<T>> build() {
    _query = '';
    _filters = {...initialFilters};
    return _load(1);
  }

  Future<PagedState<T>> _load(int page) async {
    final p = await fetch(
      ListParams(page: page, query: _query, extra: _filters),
    );
    return PagedState(
      items: p.items,
      page: p.pageNumber,
      hasMore: p.hasMore,
      totalCount: p.totalCount,
    );
  }

  Future<void> refresh() async {
    final epoch = ++_epoch;
    state = AsyncLoading<PagedState<T>>().copyWithPrevious(state);
    final result = await AsyncValue.guard(() => _load(1));
    if (epoch == _epoch) state = result;
  }

  Future<void> search(String q) {
    _query = q;
    return refresh();
  }

  Future<void> setFilter(String key, String? value) {
    _filters = {..._filters};
    value == null ? _filters.remove(key) : _filters[key] = value;
    return refresh();
  }

  Future<void> loadMore() async {
    final cur = state.valueOrNull;
    if (cur == null || !cur.hasMore || cur.loadingMore) return;
    final epoch = _epoch;
    state = AsyncData(cur.copyWith(loadingMore: true, clearError: true));
    try {
      final next = await _load(cur.page + 1);
      if (epoch != _epoch) return;
      state = AsyncData(
        PagedState(
          items: [...cur.items, ...next.items],
          page: next.page,
          hasMore: next.hasMore,
          totalCount: next.totalCount,
        ),
      );
    } catch (e) {
      if (epoch != _epoch) return;
      state = AsyncData(cur.copyWith(loadingMore: false, moreError: e));
    }
  }
}

/// One filter shown as a row of chips above the list.
class FilterSpec {
  const FilterSpec({
    required this.key,
    required this.label,
    required this.options,
    this.required = false,
  });
  final String key;
  final String label;

  /// value -> label
  final Map<String, String> options;

  /// A required filter has no "All" chip (the API needs a value).
  final bool required;
}

/// A searchable, filterable, infinitely scrolling list on top of a [PagedController].
class PagedListScreen<T> extends ConsumerStatefulWidget {
  const PagedListScreen({
    super.key,
    required this.provider,
    required this.itemBuilder,
    this.searchHint,
    this.filters = const [],
    this.emptyMessage = 'Nothing found',
  });

  final AsyncNotifierProvider<PagedController<T>, PagedState<T>> provider;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String? searchHint;
  final List<FilterSpec> filters;
  final String emptyMessage;

  @override
  ConsumerState<PagedListScreen<T>> createState() => _PagedListScreenState<T>();
}

class _PagedListScreenState<T> extends ConsumerState<PagedListScreen<T>> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) {
        ref.read(widget.provider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  /// When the first page does not fill the screen nothing scrolls, so keep
  /// loading until it does (or there is no more).
  void _fillViewport() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final data = ref.read(widget.provider).valueOrNull;
      if (data != null &&
          data.hasMore &&
          !data.loadingMore &&
          data.moreError == null &&
          _scroll.position.maxScrollExtent <= 0) {
        ref.read(widget.provider.notifier).loadMore();
      }
    });
  }

  void _onSearchChanged(String v) {
    setState(() {}); // show or hide the clear button
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 450),
      () => ref.read(widget.provider.notifier).search(v),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(widget.provider);
    final controller = ref.read(widget.provider.notifier);
    final scheme = Theme.of(context).colorScheme;

    final header = <Widget>[
      if (widget.searchHint != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, Gap.sm),
          child: SearchBar(
            controller: _search,
            hintText: widget.searchHint,
            leading: const Icon(Icons.search),
            elevation: const WidgetStatePropertyAll(0),
            backgroundColor: WidgetStatePropertyAll(
              scheme.surfaceContainerHigh,
            ),
            onChanged: _onSearchChanged,
            trailing: [
              if (_search.text.isNotEmpty)
                IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _search.clear();
                    controller.search('');
                    setState(() {});
                  },
                ),
            ],
          ),
        ),
      for (final f in widget.filters)
        _FilterRow(
          spec: f,
          selected: controller.filters[f.key],
          onSelected: (v) => controller.setFilter(f.key, v),
        ),
      if (async.isLoading && async.hasValue)
        const LinearProgressIndicator(minHeight: 2),
    ];

    Widget body;
    if (async.hasError && !async.hasValue) {
      body = ErrorState(error: async.error!, onRetry: controller.refresh);
    } else if (!async.hasValue) {
      body = const SkeletonList();
    } else {
      final data = async.requireValue;
      _fillViewport();
      body = data.items.isEmpty
          ? EmptyState(message: widget.emptyMessage)
          : RefreshIndicator(
              onRefresh: controller.refresh,
              child: ListView.separated(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  Gap.md,
                  Gap.sm,
                  Gap.md,
                  Gap.xl,
                ),
                itemCount: data.items.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
                itemBuilder: (context, i) {
                  if (i < data.items.length) {
                    return widget.itemBuilder(context, data.items[i]);
                  }
                  return _Footer(state: data, onRetry: controller.loadMore);
                },
              ),
            );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Column(
          children: [
            ...header,
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.spec,
    required this.selected,
    required this.onSelected,
  });
  final FilterSpec spec;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: Gap.md,
          vertical: Gap.xs,
        ),
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: Gap.sm),
              child: Text(
                '${spec.label}:',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
          ),
          if (!spec.required)
            Padding(
              padding: const EdgeInsets.only(right: Gap.sm),
              child: ChoiceChip(
                label: const Text('All'),
                selected: selected == null,
                onSelected: (_) => onSelected(null),
              ),
            ),
          for (final e in spec.options.entries)
            Padding(
              padding: const EdgeInsets.only(right: Gap.sm),
              child: ChoiceChip(
                label: Text(e.value),
                selected: selected == e.key,
                onSelected: (_) => onSelected(e.key),
              ),
            ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.state, required this.onRetry});
  final PagedState<dynamic> state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.loadingMore) {
      return const Padding(
        padding: EdgeInsets.all(Gap.md),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (state.moreError != null) {
      final msg = state.moreError is Failure
          ? (state.moreError as Failure).message
          : 'Could not load more.';
      return Padding(
        padding: const EdgeInsets.all(Gap.sm),
        child: Center(
          child: TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text('$msg Tap to retry'),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(Gap.md),
      child: Center(
        child: Text(
          '${state.totalCount} total',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}

/// A non-paged list (the API returns a plain array).
class SimpleListScreen<T> extends ConsumerWidget {
  const SimpleListScreen({
    super.key,
    required this.provider,
    required this.itemBuilder,
    this.emptyMessage = 'Nothing found',
  });
  final AutoDisposeFutureProvider<List<T>> provider;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(provider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: async.when(
          loading: () => const SkeletonList(),
          error: (e, _) =>
              ErrorState(error: e, onRetry: () => ref.invalidate(provider)),
          data: (items) => items.isEmpty
              ? EmptyState(message: emptyMessage)
              : RefreshIndicator(
                  onRefresh: () async => ref.refresh(provider.future),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(Gap.md),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
                    itemBuilder: (c, i) => itemBuilder(c, items[i]),
                  ),
                ),
        ),
      ),
    );
  }
}

/// A single object shown as label/value rows.
class DetailRowsScreen<T> extends ConsumerWidget {
  const DetailRowsScreen({
    super.key,
    required this.provider,
    required this.rows,
  });
  final AutoDisposeFutureProvider<T> provider;
  final List<(String, String)> Function(T value) rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(provider);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: async.when(
          loading: () => const SkeletonList(count: 6),
          error: (e, _) =>
              ErrorState(error: e, onRetry: () => ref.invalidate(provider)),
          data: (value) => RefreshIndicator(
            onRefresh: () async => ref.refresh(provider.future),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(Gap.md),
              children: [
                Card(
                  child: Column(
                    children: [
                      for (final (i, r) in rows(value).indexed) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          title: Text(r.$1),
                          trailing: Text(
                            r.$2,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Standard row card used by the list screens.
class ListCard extends StatelessWidget {
  const ListCard({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.md,
            vertical: Gap.sm + 2,
          ),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: Gap.md)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: Gap.sm),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
