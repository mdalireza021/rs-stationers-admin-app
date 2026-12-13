import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/files/domain/exported_file.dart';
import 'package:rs_sta_admin_app/core/files/domain/file_services.dart';
import 'package:rs_sta_admin_app/core/files/domain/picked_file.dart';
import 'package:rs_sta_admin_app/core/files/domain/transfer_control.dart';
import 'package:rs_sta_admin_app/core/files/files_providers.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/exports/data/datasources/exports_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/exports/domain/entities/export_target.dart';
import 'package:rs_sta_admin_app/features/exports/domain/repositories/exports_repository.dart';
import 'package:rs_sta_admin_app/features/exports/presentation/providers/exports_providers.dart';
import 'package:rs_sta_admin_app/features/exports/presentation/widgets/export_csv_button.dart';
import 'package:rs_sta_admin_app/features/firebase_service_account/domain/entities/firebase_service_account_status.dart';
import 'package:rs_sta_admin_app/features/firebase_service_account/domain/repositories/firebase_service_account_repository.dart';
import 'package:rs_sta_admin_app/features/firebase_service_account/presentation/providers/firebase_service_account_providers.dart';
import 'package:rs_sta_admin_app/features/firebase_service_account/presentation/widgets/firebase_service_account_card.dart';
import 'package:rs_sta_admin_app/features/pictures/domain/entities/uploaded_picture.dart';
import 'package:rs_sta_admin_app/features/pictures/domain/repositories/pictures_repository.dart';
import 'package:rs_sta_admin_app/features/pictures/domain/usecases/upload_picture.dart';

PickedFile _file(String name, int size) =>
    PickedFile(name: name, bytes: Uint8List(size), mimeType: 'x/y');

class _Picker implements FilePickerService {
  _Picker(this.next);
  Object? next; // a PickedFile, a Failure to throw, or null (cancelled)
  int calls = 0;
  @override
  Future<PickedFile?> pick(FileRule rule) async {
    calls++;
    if (next is Failure) throw next!;
    return next as PickedFile?;
  }

  @override
  Future<PickedFiles> pickMany(FileRule rule) async => PickedFiles.none;
}

class _Saver implements FileSaver {
  final exported = <String>[];
  @override
  Future<bool> export(Uint8List bytes, String name, String mimeType) async {
    exported.add(name);
    return true;
  }

  @override
  Future<void> clear() async {}
}

class _Pictures implements PicturesRepository {
  int calls = 0;
  @override
  Future<Result<UploadedPicture>> upload(
    PickedFile file, {
    ProgressListener? onProgress,
    Cancellation? cancellation,
  }) async {
    calls++;
    return const Ok(
      UploadedPicture(
        publicId: 'p/1',
        imageUrl: 'https://img/600.jpg',
        thumbImageUrl: 'https://img/150.jpg',
        fullSizeImageUrl: 'https://img/full.jpg',
        width: 10,
        height: 10,
        contentType: 'image/png',
        size: 10,
      ),
    );
  }
}

class _Firebase implements FirebaseServiceAccountRepository {
  _Firebase(this.status);
  FirebaseServiceAccountStatus status;
  Result<FirebaseServiceAccountStatus>? uploadResult;
  final uploaded = <String>[];

  @override
  Future<Result<FirebaseServiceAccountStatus>> getStatus() async => Ok(status);

  @override
  Future<Result<FirebaseServiceAccountStatus>> upload(
    PickedFile file, {
    ProgressListener? onProgress,
  }) async {
    uploaded.add(file.name);
    final r =
        uploadResult ??
        const Ok(
          FirebaseServiceAccountStatus(
            configured: true,
            encryptionAvailable: true,
            projectId: 'rs-new',
          ),
        );
    if (r case Ok(:final value)) status = value;
    return r;
  }
}

const _empty = FirebaseServiceAccountStatus(
  configured: false,
  encryptionAvailable: true,
);

Future<void> _pumpCard(WidgetTester t, _Firebase repo, _Picker picker) async {
  t.view.physicalSize = const Size(900, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        firebaseServiceAccountRepositoryProvider.overrideWithValue(repo),
        filePickerServiceProvider.overrideWithValue(picker),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: FirebaseServiceAccountCard()),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  group('UploadPictureUseCase', () {
    test('refuses a file over 4 MB without calling the API', () async {
      final repo = _Pictures();
      final r = await UploadPictureUseCase(repo)(
        UploadPictureParams(_file('big.png', 5 * 1024 * 1024)),
      );
      expect(r, isA<Err<UploadedPicture>>());
      expect((r as Err).failure, isA<FileRejectedFailure>());
      expect(repo.calls, 0);
    });

    test('uploads an allowed picture', () async {
      final repo = _Pictures();
      final r = await UploadPictureUseCase(repo)(
        UploadPictureParams(_file('a.webp', 100)),
      );
      expect((r as Ok<UploadedPicture>).value.imageUrl, 'https://img/600.jpg');
    });
  });

  group('Firebase service account card', () {
    testWidgets('not configured: upload a key', (t) async {
      final repo = _Firebase(_empty);
      final picker = _Picker(_file('key.json', 2000));
      await _pumpCard(t, repo, picker);
      expect(find.text('Not configured'), findsOneWidget);

      await t.tap(find.text('Upload key'));
      await t.pumpAndSettle();
      expect(repo.uploaded, ['key.json']);
      expect(find.text('Configured'), findsOneWidget);
      expect(find.text('rs-new'), findsOneWidget);
      expect(find.text('Firebase service account saved'), findsOneWidget);
    });

    testWidgets('replacing asks to type REPLACE first', (t) async {
      final repo = _Firebase(
        const FirebaseServiceAccountStatus(
          configured: true,
          encryptionAvailable: true,
          projectId: 'rs-old',
        ),
      );
      final picker = _Picker(_file('key.json', 2000));
      await _pumpCard(t, repo, picker);
      await t.tap(find.text('Replace key'));
      await t.pumpAndSettle();
      final replace = find.widgetWithText(FilledButton, 'Replace');
      expect(t.widget<FilledButton>(replace).onPressed, isNull);

      await t.enterText(find.byType(TextField), 'REPLACE');
      await t.pump();
      await t.tap(replace);
      await t.pumpAndSettle();
      expect(picker.calls, 1);
      expect(repo.uploaded, ['key.json']);
    });

    testWidgets('a wrong file is refused on the device', (t) async {
      final repo = _Firebase(_empty);
      final picker = _Picker(const FileRejectedFailure('Choose a JSON file.'));
      await _pumpCard(t, repo, picker);
      await t.tap(find.text('Upload key'));
      await t.pumpAndSettle();
      expect(find.text('Choose a JSON file.'), findsOneWidget);
      expect(repo.uploaded, isEmpty);
    });

    testWidgets('server errors are explained', (t) async {
      final repo = _Firebase(_empty)
        ..uploadResult = const Err(
          ValidationFailure('Not a Firebase service account file', [
            'private_key is missing',
          ]),
        );
      await _pumpCard(t, repo, _Picker(_file('key.json', 10)));
      await t.tap(find.text('Upload key'));
      await t.pumpAndSettle();
      expect(find.text('Not a Firebase service account file'), findsOneWidget);
      expect(find.text('• private_key is missing'), findsOneWidget);

      repo.uploadResult = const Err(PayloadTooLargeFailure('File too large'));
      await t.tap(find.text('Upload key'));
      await t.pumpAndSettle();
      expect(find.text('The file is larger than 32 KB.'), findsOneWidget);
    });

    testWidgets('no encryption key: upload is off', (t) async {
      final repo = _Firebase(
        const FirebaseServiceAccountStatus(
          configured: false,
          encryptionAvailable: false,
        ),
      );
      await _pumpCard(t, repo, _Picker(null));
      expect(
        find.text('The server is not set up to store credentials.'),
        findsOneWidget,
      );
      final b = find.widgetWithText(FilledButton, 'Upload key');
      expect(t.widget<FilledButton>(b).onPressed, isNull);
    });
  });

  group('CSV export', () {
    test('sends the filters without paging and names the file', () async {
      RequestOptions? sent;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (o, h) {
              sent = o;
              h.resolve(
                Response(
                  requestOptions: o,
                  statusCode: 200,
                  data: utf8.encode('id\n1\n'),
                ),
              );
            },
          ),
        );
      final f =
          await ExportsRemoteDataSource(
            dio,
            now: () => DateTime(2026, 12, 7),
          ).exportCsv(
            ExportTarget.orders,
            const ListParams(
              page: 3,
              pageSize: 50,
              query: '1042',
              extra: {'orderStatus': 'Pending'},
            ),
          );
      expect(sent!.path, '/admin/orders/export');
      expect(sent!.queryParameters, {'q': '1042', 'orderStatus': 'Pending'});
      expect(f.name, 'orders-2026-12-07.csv');
      expect(f.mimeType, 'text/csv');
    });

    testWidgets('the button hands the file to the share sheet', (t) async {
      t.view.physicalSize = const Size(1200, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final saver = _Saver();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            fileSaverProvider.overrideWithValue(saver),
            exportsRepositoryProvider.overrideWithValue(_Exports()),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ExportCsvButton(
                target: ExportTarget.customers,
                params: () => const ListParams(),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Export CSV'));
      await t.pumpAndSettle();
      expect(saver.exported, ['customers.csv']);
      expect(find.text('Exported customers.csv'), findsOneWidget);
    });
  });
}

class _Exports implements ExportsRepository {
  @override
  Future<Result<ExportedFile>> exportCsv(
    ExportTarget target,
    ListParams params, {
    ProgressListener? onProgress,
  }) async => Ok(
    ExportedFile(
      bytes: Uint8List.fromList(utf8.encode('id\n')),
      name: '${target.fileStem}.csv',
      mimeType: 'text/csv',
    ),
  );
}
