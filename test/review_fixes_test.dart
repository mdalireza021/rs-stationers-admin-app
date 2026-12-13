/// Regression tests for the problems found reviewing the UI kit.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/files/data/file_saver_impl.dart';
import 'package:rs_sta_admin_app/core/files/domain/file_services.dart';
import 'package:rs_sta_admin_app/core/files/domain/picked_file.dart';
import 'package:rs_sta_admin_app/core/files/domain/transfer_control.dart';
import 'package:rs_sta_admin_app/core/files/files_providers.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/core/ui/paged_list.dart';
import 'package:rs_sta_admin_app/features/manufacturers/domain/entities/manufacturer_detail.dart';
import 'package:rs_sta_admin_app/features/manufacturers/domain/entities/manufacturer_summary.dart';
import 'package:rs_sta_admin_app/features/manufacturers/domain/repositories/manufacturers_repository.dart';
import 'package:rs_sta_admin_app/features/manufacturers/presentation/providers/manufacturers_providers.dart';
import 'package:rs_sta_admin_app/features/manufacturers/presentation/screens/manufacturer_form_screen.dart';
import 'package:rs_sta_admin_app/features/pictures/domain/entities/uploaded_picture.dart';
import 'package:rs_sta_admin_app/features/pictures/domain/repositories/pictures_repository.dart';
import 'package:rs_sta_admin_app/features/pictures/presentation/providers/pictures_providers.dart';

class _Brands implements ManufacturersRepository {
  Result<ManufacturerDetail>? saveResult;
  final saved = <ManufacturerInput>[];

  @override
  Future<Result<ManufacturerDetail>> saveManufacturer(
    int? id,
    ManufacturerInput input,
  ) async {
    saved.add(input);
    return saveResult ??
        Ok(ManufacturerDetail(manufacturerId: 1, input: input));
  }

  @override
  Future<Result<ManufacturerDetail>> getManufacturer(int id) async =>
      const Err(NotFoundFailure());
  @override
  Future<Result<void>> deleteManufacturer(int id) async => const Ok(null);
  @override
  Future<Result<List<ManufacturerSummary>>> getManufacturers() async =>
      const Ok([]);
}

class _Picker implements FilePickerService {
  @override
  Future<PickedFile?> pick(FileRule rule) async =>
      PickedFile(name: 'a.png', bytes: Uint8List(8), mimeType: 'image/png');

  @override
  Future<PickedFiles> pickMany(FileRule rule) async => PickedFiles.none;
}

class _SlowPictures implements PicturesRepository {
  final done = Completer<Result<UploadedPicture>>();
  @override
  Future<Result<UploadedPicture>> upload(
    PickedFile file, {
    ProgressListener? onProgress,
    Cancellation? cancellation,
  }) => done.future;
}

const _picture = UploadedPicture(
  publicId: 'p',
  imageUrl: 'https://img.test/600.png',
  thumbImageUrl: 'https://img.test/150.png',
  fullSizeImageUrl: 'https://img.test/full.png',
  width: 1,
  height: 1,
  contentType: 'image/png',
  size: 8,
);

void _size(WidgetTester t, double w, double h) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<(_Brands, GoRouter, _SlowPictures)> _brandForm(WidgetTester t) async {
  final brands = _Brands();
  final pictures = _SlowPictures();
  final router = GoRouter(
    initialLocation: '/manufacturers',
    routes: [
      GoRoute(
        path: '/manufacturers',
        builder: (_, _) => const Scaffold(body: Text('Brand list')),
      ),
      GoRoute(path: '/new', builder: (_, _) => const ManufacturerFormScreen()),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        manufacturersRepositoryProvider.overrideWithValue(brands),
        picturesRepositoryProvider.overrideWithValue(pictures),
        filePickerServiceProvider.overrideWithValue(_Picker()),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  router.push('/new');
  await t.pumpAndSettle();
  return (brands, router, pictures);
}

Finder get _name => find.widgetWithText(TextFormField, 'Name *');

class _Flaky extends PagedController<String> {
  static bool fail = false;
  @override
  Future<Paged<String>> fetch(ListParams p) async {
    if (fail) throw const NetworkFailure('No connection.');
    return Paged(
      items: ['row ${p.page}'],
      pageNumber: p.page,
      pageSize: p.pageSize,
      totalCount: 60,
      totalPages: 3,
    );
  }
}

final _flaky = AsyncNotifierProvider<_Flaky, PagedState<String>>(_Flaky.new);

class _Counting extends PagedController<String> {
  static int calls = 0;
  @override
  Future<Paged<String>> fetch(ListParams p) async {
    calls++;
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return const Paged(
      items: ['row'],
      pageNumber: 1,
      pageSize: 20,
      totalCount: 1,
      totalPages: 1,
    );
  }
}

final _counting = AsyncNotifierProvider<_Counting, PagedState<String>>(
  _Counting.new,
);

void main() {
  test('A8: an export leaves no file behind', () async {
    final temp = await Directory.systemTemp.createTemp('export_test');
    addTearDown(() => temp.delete(recursive: true));
    String? shared;
    final saver = FileSaverImpl(
      temporaryDirectory: () async => temp,
      shareSheet: (params) async {
        shared = await File(params.files!.single.path).readAsString();
        return const ShareResult('', ShareResultStatus.success);
      },
    );
    final sent = await saver.export(
      Uint8List.fromList('a@b.test'.codeUnits),
      'customers.csv',
      'text/csv',
    );
    expect(sent, isTrue);
    expect(shared, 'a@b.test');
    expect(temp.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  testWidgets('A1: a rejected field does not block the next save', (t) async {
    _size(t, 500, 1600);
    final (brands, _, _) = await _brandForm(t);
    brands.saveResult = const Err(
      ValidationFailure('Validation failed', ['displayOrder is too small']),
    );
    await t.enterText(_name, 'Matador');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('DisplayOrder is too small'), findsOneWidget);

    brands.saveResult = null;
    await t.enterText(find.widgetWithText(TextFormField, 'Display order'), '5');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(brands.saved, hasLength(2));
    expect(find.text('Brand list'), findsOneWidget);
  });

  testWidgets('A2: a failed page change is shown and can be retried', (
    t,
  ) async {
    _size(t, 1200, 800);
    _Flaky.fail = false;
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: PagedListScreen<String>(
              provider: _flaky,
              itemBuilder: (_, r) => ListCard(title: r),
              columns: [TableColumnSpec.text<String>('Name', (r) => r)],
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    _Flaky.fail = true;
    await t.tap(find.text('2'));
    await t.pumpAndSettle();
    expect(find.text('No connection.'), findsOneWidget);

    _Flaky.fail = false;
    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();
    expect(find.text('row 2'), findsOneWidget);
    expect(find.text('No connection.'), findsNothing);
  });

  testWidgets('A4: system back with edits asks only once', (t) async {
    _size(t, 500, 1600);
    await _brandForm(t);
    await t.enterText(_name, 'Draft');
    await t.pump();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.tap(find.text('Discard'));
    await t.pumpAndSettle();
    expect(find.text('Discard changes?'), findsNothing);
    expect(find.text('Brand list'), findsOneWidget);
  });

  testWidgets('A5: saving waits for a picture upload', (t) async {
    _size(t, 500, 1600);
    final (brands, _, pictures) = await _brandForm(t);
    await t.enterText(_name, 'Matador');
    await t.tap(find.text('Upload'));
    await t.pump();
    await t.tap(find.text('Save'), warnIfMissed: false);
    await t.pump();
    expect(brands.saved, isEmpty);

    pictures.done.complete(const Ok(_picture));
    await t.pump();
    await t.pump();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(brands.saved.single.pictureUrl, _picture.imageUrl);
  });

  testWidgets('A5: leaving during an upload does not throw', (t) async {
    _size(t, 500, 1600);
    final (_, router, pictures) = await _brandForm(t);
    await t.tap(find.text('Upload'));
    await t.pump();
    router.go('/manufacturers');
    await t.pumpAndSettle();
    pictures.done.complete(const Ok(_picture));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('A6: a failed save scrolls its banner into view', (t) async {
    _size(t, 400, 420);
    final (brands, _, _) = await _brandForm(t);
    brands.saveResult = const Err(ConflictFailure('The slug is already used.'));
    await t.enterText(_name, 'Matador');
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, -900));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(
      find.text('The slug is already used.').hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('the pagination bar fits beside the menu on a small tablet', (
    t,
  ) async {
    for (final width in [560.0, 640.0, 820.0]) {
      _size(t, width, 600);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PaginationBar(
              page: 50,
              totalPages: 100,
              totalCount: 2000,
              pageSize: 20,
              onPage: (_) {},
              onPageSize: (_) {},
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull, reason: 'at $width');
    }
  });

  testWidgets('back to top sits above the screen action button', (t) async {
    _size(t, 400, 700);
    _Flaky.fail = false;
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () {},
              label: const Text('New product'),
            ),
            body: PagedListScreen<String>(
              provider: _flaky,
              itemBuilder: (_, r) => ListCard(title: r),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final top = t.getRect(find.byTooltip('Back to top', skipOffstage: false));
    final add = t.getRect(find.byType(FloatingActionButton).first);
    expect(top.overlaps(add), isFalse);
  });

  testWidgets('a tablet list is fetched once on first open', (t) async {
    _size(t, 1200, 800);
    _Counting.calls = 0;
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: PagedListScreen<String>(
              provider: _counting,
              itemBuilder: (_, r) => ListCard(title: r),
              columns: [TableColumnSpec.text<String>('Name', (r) => r)],
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(_Counting.calls, 1);
  });
}
