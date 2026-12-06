import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/ui/paged_list.dart';

/// A controller whose responses the test releases by hand.
class _Controller extends PagedController<String> {
  static final pending = <String?, Completer<Paged<String>>>{};

  @override
  Future<Paged<String>> fetch(ListParams params) {
    final c = Completer<Paged<String>>();
    pending['${params.query ?? ''}#${params.page}'] = c;
    return c.future;
  }
}

final _provider = AsyncNotifierProvider<_Controller, PagedState<String>>(
  _Controller.new,
);

Paged<String> _page(List<String> items, {int page = 1, int pages = 1}) => Paged(
  items: items,
  pageNumber: page,
  pageSize: 20,
  totalCount: items.length,
  totalPages: pages,
);

void main() {
  setUp(_Controller.pending.clear);

  test('a slow older search cannot overwrite a newer one', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.listen(_provider, (_, _) {});

    _Controller.pending['#1']!.complete(_page(['all']));
    await c.read(_provider.future);

    final n = c.read(_provider.notifier);
    final first = n.search('a');
    final second = n.search('ab');
    _Controller.pending['ab#1']!.complete(_page(['ab result']));
    await second;
    _Controller.pending['a#1']!.complete(_page(['a result']));
    await first;

    expect(c.read(_provider).requireValue.items, ['ab result']);
  });

  test('a load-more answered after a refresh is dropped', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.listen(_provider, (_, _) {});

    _Controller.pending['#1']!.complete(_page(['one'], pages: 2));
    await c.read(_provider.future);

    final n = c.read(_provider.notifier);
    final more = n.loadMore();
    final refreshed = n.refresh();
    _Controller.pending['#1']!.complete(_page(['fresh']));
    await refreshed;
    _Controller.pending['#2']!.complete(_page(['stale'], page: 2, pages: 2));
    await more;

    expect(c.read(_provider).requireValue.items, ['fresh']);
  });
}
