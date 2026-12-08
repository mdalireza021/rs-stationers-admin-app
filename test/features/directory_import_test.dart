import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/files/domain/exported_file.dart';
import 'package:rs_sta_admin_app/core/files/domain/file_services.dart';
import 'package:rs_sta_admin_app/core/files/domain/picked_file.dart';
import 'package:rs_sta_admin_app/core/files/domain/transfer_control.dart';
import 'package:rs_sta_admin_app/core/files/files_providers.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/directory/data/datasources/directory_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/directory/data/models/directory_import_result_model.dart';
import 'package:rs_sta_admin_app/features/directory/data/repositories/directory_repository_impl.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/city.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/directory_import_result.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/district_detail.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/district_summary.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/place_input.dart';
import 'package:rs_sta_admin_app/features/directory/domain/repositories/directory_repository.dart';
import 'package:rs_sta_admin_app/features/directory/presentation/providers/directory_providers.dart';
import 'package:rs_sta_admin_app/features/directory/presentation/screens/directory_import_screen.dart';

/// Answers every request with [status] and [body]; keeps the request.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.status, this.body, {this.headers = const {}});
  final int status;
  final Object body;
  final Map<String, List<String>> headers;
  RequestOptions? last;
  final sent = <int>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    last = options;
    if (requestStream != null) {
      await for (final c in requestStream) {
        sent.addAll(c);
      }
    }
    final bytes = body is List<int>
        ? body as List<int>
        : utf8.encode(jsonEncode(body));
    return ResponseBody.fromBytes(
      bytes,
      status,
      headers: {
        Headers.contentTypeHeader: [
          body is List<int> ? 'text/csv' : 'application/json',
        ],
        ...headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Adapter a) =>
    Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = a;

final _csv = PickedFile(
  name: 'places.csv',
  bytes: Uint8List.fromList(utf8.encode('District,Area\nDhaka,Savar\n')),
  mimeType: 'text/csv',
);

Map<String, dynamic> _envelope(Map<String, dynamic> data) => {
  'success': true,
  'message': 'Directory imported',
  'data': data,
  'timestamp': '2026-12-08T10:00:00.000Z',
};

const _docExample = {
  'dryRun': true,
  'totalRows': 503,
  'districtsAdded': 0,
  'areasAdded': 503,
  'rowsSkipped': 0,
  'newDistricts': <String>[],
};

class _Picker implements FilePickerService {
  _Picker(this.next);
  Object? next; // a PickedFile, a Failure to throw, or null (cancelled)

  @override
  Future<PickedFile?> pick(FileRule rule) async {
    if (next is Failure) throw next!;
    return next as PickedFile?;
  }

  @override
  Future<PickedFiles> pickMany(FileRule rule) async => PickedFiles.none;
}

DirectoryImportResult _result({
  required bool dryRun,
  int districts = 1,
  int areas = 2,
  int skipped = 0,
  List<String> newDistricts = const ['Gazipur'],
}) => DirectoryImportResult(
  dryRun: dryRun,
  totalRows: districts + areas + skipped,
  districtsAdded: districts,
  areasAdded: areas,
  rowsSkipped: skipped,
  newDistricts: newDistricts,
);

class _Directory implements DirectoryRepository {
  _Directory({required this.dryRun, this.real});
  Result<DirectoryImportResult> dryRun;
  Result<DirectoryImportResult>? real;
  final imports = <bool>[];

  @override
  Future<Result<DirectoryImportResult>> importCsv(
    PickedFile file, {
    required bool dryRun,
    ProgressListener? onProgress,
  }) async {
    imports.add(dryRun);
    return dryRun ? this.dryRun : real!;
  }

  @override
  Future<Result<ExportedFile>> exportCsv({ProgressListener? onProgress}) =>
      throw UnimplementedError();

  @override
  Future<Result<Paged<DistrictSummary>>> getDistricts(ListParams params) =>
      throw UnimplementedError();

  @override
  Future<Result<List<DistrictSummary>>> getPublishedDistricts() async =>
      const Ok([]);

  @override
  Future<Result<List<City>>> getPublishedCities(int districtId) async =>
      const Ok([]);

  @override
  Future<Result<DistrictDetail>> getDistrict(int districtId) =>
      throw UnimplementedError();

  @override
  Future<Result<DistrictDetail>> saveDistrict(
    int? districtId,
    PlaceInput input,
  ) => throw UnimplementedError();

  @override
  Future<Result<void>> deleteDistrict(int districtId) =>
      throw UnimplementedError();

  @override
  Future<Result<City>> getCity(int cityId) => throw UnimplementedError();

  @override
  Future<Result<City>> saveCity({
    required int districtId,
    int? cityId,
    required PlaceInput input,
  }) => throw UnimplementedError();

  @override
  Future<Result<void>> deleteCity(int cityId) => throw UnimplementedError();
}

Future<void> _pump(WidgetTester t, _Directory repo, _Picker picker) async {
  t.view.physicalSize = const Size(1200, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        directoryRepositoryProvider.overrideWithValue(repo),
        filePickerServiceProvider.overrideWithValue(picker),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/directory/import',
          routes: [
            GoRoute(
              path: '/directory',
              builder: (_, _) => const Text('District list'),
            ),
            GoRoute(
              path: '/directory/import',
              builder: (_, _) => const DirectoryImportScreen(),
            ),
          ],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('the result model reads the documented response', () {
    final r = DirectoryImportResultModel.fromJson(_docExample);
    expect(r.dryRun, isTrue);
    expect(r.totalRows, 503);
    expect(r.areasAdded, 503);
    expect(r.newDistricts, isEmpty);
    expect(r.addsNothing, isFalse);
    // A missing list reads as empty.
    expect(
      DirectoryImportResultModel.fromJson({'districtsAdded': 1}).newDistricts,
      isEmpty,
    );
  });

  test('the CSV rule takes CSV files up to 1 MB', () {
    expect(FileRule.directoryCsv.extensions, ['csv']);
    expect(FileRule.directoryCsv.maxBytes, 1024 * 1024);
  });

  group('datasource', () {
    test('import sends the file as "file" with dryRun in the query', () async {
      final a = _Adapter(
        200,
        _envelope({
          ..._docExample,
          'newDistricts': ['Gazipur'],
        }),
      );
      final r = await DirectoryRemoteDataSource(_dio(a))
          .importCsv(_csv, dryRun: true);
      expect(a.last!.method, 'POST');
      expect(a.last!.path, '/admin/directory/import');
      expect(a.last!.queryParameters, {'dryRun': true});
      expect(a.last!.uri.query, 'dryRun=true');
      final body = latin1.decode(a.sent);
      expect(body, contains('name="file"; filename="places.csv"'));
      expect(body, contains('Dhaka,Savar'));
      expect(r.newDistricts, ['Gazipur']);
    });

    test('a real import sends dryRun=false', () async {
      final a = _Adapter(200, _envelope({..._docExample, 'dryRun': false}));
      final r = await DirectoryRemoteDataSource(_dio(a))
          .importCsv(_csv, dryRun: false);
      expect(a.last!.uri.query, 'dryRun=false');
      expect(r.dryRun, isFalse);
    });

    test('a 400 lists the row errors', () async {
      final a = _Adapter(400, {
        'success': false,
        'message': 'The file has errors',
        'errors': ['Row 3: District is required'],
      });
      final r = await DirectoryRepositoryImpl(
        DirectoryRemoteDataSource(_dio(a)),
      ).importCsv(_csv, dryRun: true);
      final f = (r as Err).failure;
      expect(f, isA<ValidationFailure>());
      expect(f.details, ['Row 3: District is required']);
    });

    test('409 and 413 map to their failures', () async {
      for (final (status, type) in [
        (409, ConflictFailure),
        (413, PayloadTooLargeFailure),
      ]) {
        final r = await DirectoryRepositoryImpl(
          DirectoryRemoteDataSource(
            _dio(_Adapter(status, {'success': false, 'message': 'No'})),
          ),
        ).importCsv(_csv, dryRun: false);
        expect((r as Err).failure.runtimeType, type);
      }
    });

    test('export downloads the CSV under the server name', () async {
      final a = _Adapter(
        200,
        utf8.encode('District,Area\nDhaka,Savar\n'),
        headers: {
          'content-disposition': ['attachment; filename="directory-2026.csv"'],
        },
      );
      final f = await DirectoryRemoteDataSource(_dio(a)).exportCsv();
      expect(a.last!.method, 'GET');
      expect(a.last!.path, '/admin/directory/export');
      expect(f.name, 'directory-2026.csv');
      expect(f.mimeType, 'text/csv');
      expect(utf8.decode(f.bytes), startsWith('District,Area'));
    });
  });

  group('import screen', () {
    testWidgets('dry run, confirm, import, shipping reminder', (t) async {
      final repo = _Directory(
        dryRun: Ok(_result(dryRun: true)),
        real: Ok(_result(dryRun: false)),
      );
      await _pump(t, repo, _Picker(_csv));

      expect(find.textContaining('District,Area'), findsOneWidget);
      await t.tap(find.text('Choose CSV file'));
      await t.pumpAndSettle();

      expect(repo.imports, [true]);
      expect(find.text('places.csv'), findsOneWidget);
      expect(find.text('This file would add:'), findsOneWidget);
      expect(find.text('Gazipur'), findsOneWidget);

      await t.tap(find.widgetWithText(FilledButton, 'Import'));
      await t.pumpAndSettle();
      expect(find.text('Import 1 district and 2 areas?'), findsOneWidget);
      expect(find.textContaining('requires customers to pick'), findsOneWidget);
      await t.tap(find.text('Import').last);
      await t.pumpAndSettle();

      expect(repo.imports, [true, false]);
      expect(find.text('Imported'), findsOneWidget);
      expect(find.textContaining('Check shipping rates'), findsOneWidget);

      await t.tap(find.text('Back to districts'));
      await t.pumpAndSettle();
      expect(find.text('District list'), findsOneWidget);
    });

    testWidgets('cancelling the confirm imports nothing', (t) async {
      final repo = _Directory(dryRun: Ok(_result(dryRun: true)));
      await _pump(t, repo, _Picker(_csv));
      await t.tap(find.text('Choose CSV file'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Import'));
      await t.pumpAndSettle();
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(repo.imports, [true]);
      expect(find.text('This file would add:'), findsOneWidget);
    });

    testWidgets('row errors are listed and there is no retry', (t) async {
      final repo = _Directory(
        dryRun: const Err(
          ValidationFailure('The file has errors', [
            'Row 3: District is required',
          ]),
        ),
      );
      await _pump(t, repo, _Picker(_csv));
      await t.tap(find.text('Choose CSV file'));
      await t.pumpAndSettle();
      expect(find.text('• Row 3: District is required'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
      expect(find.text('Choose another file'), findsOneWidget);
    });

    testWidgets('a file that adds nothing cannot be imported', (t) async {
      final repo = _Directory(
        dryRun: Ok(
          _result(
            dryRun: true,
            districts: 0,
            areas: 0,
            skipped: 4,
            newDistricts: const [],
          ),
        ),
      );
      await _pump(t, repo, _Picker(_csv));
      await t.tap(find.text('Choose CSV file'));
      await t.pumpAndSettle();
      expect(find.textContaining('nothing to import'), findsOneWidget);
      final button = t.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Import'),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('a conflict says so and can be run again', (t) async {
      final repo = _Directory(
        dryRun: Ok(_result(dryRun: true)),
        real: const Err(ConflictFailure('Conflict')),
      );
      await _pump(t, repo, _Picker(_csv));
      await t.tap(find.text('Choose CSV file'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Import'));
      await t.pumpAndSettle();
      await t.tap(find.text('Import').last);
      await t.pumpAndSettle();

      expect(
        find.textContaining('Someone changed the directory'),
        findsOneWidget,
      );
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      expect(repo.imports, [true, false, true]);
      expect(find.text('This file would add:'), findsOneWidget);
    });

    testWidgets('a file refused on the device shows why', (t) async {
      final repo = _Directory(dryRun: Ok(_result(dryRun: true)));
      await _pump(
        t,
        repo,
        _Picker(const FileRejectedFailure('places.xlsx is not a CSV file.')),
      );
      await t.tap(find.text('Choose CSV file'));
      await t.pumpAndSettle();
      expect(find.text('places.xlsx is not a CSV file.'), findsOneWidget);
      expect(repo.imports, isEmpty);
    });
  });
}
