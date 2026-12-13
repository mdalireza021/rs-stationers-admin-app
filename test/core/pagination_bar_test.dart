import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/ui/paged_list.dart';

class _Rows extends PagedController<String> {
  static final asked = <ListParams>[];
  @override
  Future<Paged<String>> fetch(ListParams params) async {
    asked.add(params);
    return Paged(
      items: [for (var i = 0; i < 3; i++) 'row ${params.page}.$i'],
      pageNumber: params.page,
      pageSize: params.pageSize,
      totalCount: 60,
      totalPages: 3,
    );
  }
}

final _rows = AsyncNotifierProvider<_Rows, PagedState<String>>(_Rows.new);

Widget _list() => ProviderScope(
  child: MaterialApp(
    home: Scaffold(
      body: PagedListScreen<String>(
        provider: _rows,
        searchHint: 'Search',
        itemBuilder: (_, r) => ListCard(title: r),
        columns: [TableColumnSpec.text<String>('Name', (r) => r)],
      ),
    ),
  ),
);

void main() {
  Future<List<int>> pump(WidgetTester t, {int page = 3}) async {
    final picked = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaginationBar(
            page: page,
            totalPages: 10,
            totalCount: 195,
            pageSize: 20,
            onPage: picked.add,
            onPageSize: (_) {},
          ),
        ),
      ),
    );
    return picked;
  }

  testWidgets('shows the range and jumps to a page', (t) async {
    t.view.physicalSize = const Size(1200, 600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final picked = await pump(t);
    expect(find.text('41–60 of 195'), findsOneWidget);
    await t.tap(find.text('4'));
    await t.tap(find.byTooltip('Last page'));
    await t.tap(find.byTooltip('Previous page'));
    expect(picked, [4, 10, 2]);
  });

  testWidgets('the first page cannot go back', (t) async {
    t.view.physicalSize = const Size(1200, 600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final picked = await pump(t, page: 1);
    await t.tap(find.byTooltip('First page'));
    expect(picked, isEmpty);
    expect(find.text('1–20 of 195'), findsOneWidget);
  });

  testWidgets('wide screens get a table with page numbers', (t) async {
    t.view.physicalSize = const Size(1200, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    _Rows.asked.clear();
    await t.pumpWidget(_list());
    await t.pumpAndSettle();
    expect(find.text('NAME'), findsOneWidget); // table header
    expect(find.byType(PaginationBar), findsOneWidget);
    expect(find.byType(ListCard), findsNothing);

    await t.tap(find.text('2'));
    await t.pumpAndSettle();
    expect(find.text('row 2.0'), findsOneWidget);
    expect(find.text('row 1.0'), findsNothing); // replaced, not appended
  });

  testWidgets('phones keep the card list', (t) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_list());
    await t.pumpAndSettle();
    expect(find.byType(PaginationBar), findsNothing);
    expect(find.byType(ListCard), findsWidgets);
  });
}
