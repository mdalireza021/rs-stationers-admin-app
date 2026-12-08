import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/ui/paged_list.dart';

/// A controller whose responses the test releases by hand.
class _Controller extends PagedController<String> {
  static final pending = <String?, Completer<Paged<String>>>{};
  static final sizes = <int>[];

  @override
  Future<Paged<String>> fetch(ListParams params) {
    final c = Completer<Paged<String>>();
    pending['${params.query ?? ''}#${params.page}'] = c;
    sizes.add(params.pageSize);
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
  setUp(() {
    _Controller.pending.clear();
    _Controller.sizes.clear();
  });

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

  group('paged mode', () {
    Future<(ProviderContainer, _Controller)> start() async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      c.listen(_provider, (_, _) {});
      _Controller.pending['#1']!.complete(_page(['p1'], pages: 5));
      await c.read(_provider.future);
      final n = c.read(_provider.notifier);
      await n.setMode(PageMode.paged); // page 1 already shown: no reload
      return (c, n);
    }

    test('goToPage replaces the rows instead of appending', () async {
      final (c, n) = await start();
      final go = n.goToPage(3);
      _Controller.pending['#3']!.complete(_page(['p3'], page: 3, pages: 5));
      await go;
      final s = c.read(_provider).requireValue;
      expect(s.items, ['p3']);
      expect(s.page, 3);
      expect(s.totalPages, 5);
    });

    test('loadMore does nothing in paged mode', () async {
      final (_, n) = await start();
      await n.loadMore();
      expect(_Controller.pending.containsKey('#2'), isFalse);
    });

    test('a slow page jump cannot overwrite a newer one', () async {
      final (c, n) = await start();
      final a = n.goToPage(2);
      final b = n.goToPage(4);
      _Controller.pending['#4']!.complete(_page(['p4'], page: 4, pages: 5));
      await b;
      _Controller.pending['#2']!.complete(_page(['p2'], page: 2, pages: 5));
      await a;
      expect(c.read(_provider).requireValue.items, ['p4']);
    });

    test('setPageSize restarts at page 1 with the new size', () async {
      final (c, n) = await start();
      final r = n.setPageSize(50);
      _Controller.pending['#1']!.complete(_page(['big'], pages: 1));
      await r;
      expect(_Controller.sizes.last, 50);
      expect(c.read(_provider).requireValue.pageSize, 50);
      expect(n.currentParams.pageSize, 50);
    });

    test('going back to infinite resets the page size', () async {
      final (_, n) = await start();
      final r = n.setPageSize(100);
      _Controller.pending['#1']!.complete(_page(['x']));
      await r;
      final back = n.setMode(PageMode.infinite);
      _Controller.pending['#1']!.complete(_page(['y']));
      await back;
      expect(_Controller.sizes.last, 20);
    });
  });

  group('pageWindow', () {
    test('few pages are all shown', () {
      expect(pageWindow(2, 4), [1, 2, 3, 4]);
    });
    test('gaps around the current page', () {
      expect(pageWindow(10, 20), [1, null, 9, 10, 11, null, 20]);
    });
    test('the window keeps its width at the ends', () {
      expect(pageWindow(1, 20), [1, 2, 3, 4, 5, null, 20]);
      expect(pageWindow(20, 20), [1, null, 16, 17, 18, 19, 20]);
    });
  });
}
