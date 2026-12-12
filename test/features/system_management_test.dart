import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rs_sta_admin_app/core/api/api_client.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/permissions.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/system_management/data/datasources/bucket_transfer.dart';
import 'package:rs_sta_admin_app/features/system_management/data/datasources/system_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/system_management/domain/entities/system_application.dart';
import 'package:rs_sta_admin_app/features/system_management/domain/entities/system_job.dart';
import 'package:rs_sta_admin_app/features/system_management/domain/entities/system_restore.dart';
import 'package:rs_sta_admin_app/features/system_management/domain/repositories/system_repository.dart';
import 'package:rs_sta_admin_app/features/system_management/presentation/providers/system_providers.dart';
import 'package:rs_sta_admin_app/features/system_management/presentation/screens/system_restore_screen.dart';
import 'package:rs_sta_admin_app/features/system_management/presentation/screens/system_screen.dart';

/// Records every request and answers from [answer].
class _Adapter implements HttpClientAdapter {
  _Adapter(this.answer);
  final ({int status, Object? body}) Function(RequestOptions o) answer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final a = answer(options);
    return ResponseBody.fromBytes(
      utf8.encode(jsonEncode(a.body)),
      a.status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _ok(Object? data) => {
  'success': true,
  'message': 'ok',
  'data': data,
};

Map<String, dynamic> _job({
  int id = 1,
  String type = 'BACKUP',
  String status = 'QUEUED',
  Map<String, dynamic> details = const {},
  String? error,
}) => {
  'jobId': id,
  'type': type,
  'status': status,
  'backupId': 1,
  'filename': 'rs-stationers-20261212165646.dump',
  'sizeBytes': null,
  'sha256': null,
  'sourceBranchId': 'br-dev-123456',
  'targetBranchId': null,
  'pgVersion': null,
  'startedAt': null,
  'completedAt': null,
  'durationMs': null,
  'initiatedBy': 3,
  'error': error,
  'workflowRunId': null,
  'createdAt': '2026-12-12T16:56:46.653Z',
  'details': details,
};

SystemRemoteDataSource _source(_Adapter a) {
  final dio = Dio(BaseOptions(validateStatus: (s) => s != null && s < 300))
    ..httpClientAdapter = a;
  return SystemRemoteDataSource(dio);
}

Map<String, dynamic> _previewJson({bool restorable = true}) => {
  'type': 'BACKUP',
  'source': 'dump file rs-stationers-20261212.dump',
  'targetBranchId': 'br-dev-123456',
  'recoveryTimestamp': '2026-12-12T16:56:46.813Z',
  'consequences': [
    'Every table of branch br-dev-123456 is replaced with the restored data; '
        'changes made since are lost.',
    'A recovery point of the branch as it is now is created first, so this '
        'can be undone.',
  ],
  'confirmationPhrase': 'RESTORE br-dev-123456',
  'checks': [
    {'name': 'file', 'result': 'passed', 'detail': '12 bytes in storage'},
    {
      'name': 'checksum',
      'result': restorable ? 'passed' : 'failed',
      'detail': 'SHA-256 matches',
    },
  ],
  'restorable': restorable,
  'backup': {'backupId': 2, 'origin': 'UPLOADED', 'status': 'VALID'},
};

void main() {
  group('parsing', () {
    test('a queued backup job', () {
      final j = jobFromJson(_job());
      expect(j.type, JobType.backup);
      expect(j.status, JobStatus.queued);
      expect(j.status.isFinal, isFalse);
      expect(j.backupId, 1);
      expect(j.startedAt, isNull);
    });

    test('an unknown job type does not break the history', () {
      expect(jobFromJson(_job(type: 'SOMETHING_NEW')).type, JobType.other);
    });

    test('a finished restore keeps its way back and its checks', () {
      final j = jobFromJson(
        _job(
          type: 'RESTORE_RECOVERY_POINT',
          status: 'COMPLETED',
          details: {
            'preRestoreRecoveryPointId': 'br-fake-300000',
            'validation': [
              {'name': 'schema', 'detail': 'tables: 58', 'result': 'passed'},
            ],
          },
        ),
      );
      expect(j.type.isRestore, isTrue);
      expect(j.status.isFinal, isTrue);
      expect(j.preRestoreRecoveryPointId, 'br-fake-300000');
      expect(j.validationLines, ['schema: tables: 58 (passed)']);
    });

    test('a worker restore reports counts', () {
      final j = jobFromJson(
        _job(
          type: 'RESTORE_DUMP',
          status: 'COMPLETED',
          details: {
            'validation': {'tables': 58, 'customers': 0, 'migrations': 23},
          },
        ),
      );
      expect(j.validationLines, [
        'tables: 58',
        'customers: 0',
        'migrations: 23',
      ]);
    });

    test('a backup, an uploaded file and a recovery point', () {
      final b = backupFromJson({
        'backupId': 1,
        'origin': 'GENERATED',
        'status': 'AVAILABLE',
        'filename': 'a.dump',
        'sizeBytes': 12,
        'sha256': 'ab',
        'verified': true,
        'createdAt': '2026-12-12T16:56:46.654Z',
        'expiresAt': '2027-01-11T16:56:46.649Z',
      });
      expect(b.status.isReady, isTrue);
      expect(b.isUploaded, isFalse);
      expect(BackupStatus.fromApi('VALID').isReady, isTrue);
      expect(BackupStatus.fromApi('RUNNING').isOpen, isTrue);
      expect(BackupStatus.fromApi('FAILED').isReady, isFalse);

      final p = recoveryPointFromJson({
        'recoveryPointId': 'br-fake-100000',
        'name': 'rs-recovery-20261212165646-before-import',
        'sourceBranchId': 'br-dev-123456',
        'createdAt': '2026-12-12T16:56:46.787Z',
        'state': 'ready',
        'isProtected': false,
      });
      expect(p.recoveryPointId, 'br-fake-100000');
      expect(p.isProtected, isFalse);
    });

    test('a signed request keeps its headers and hides its url', () {
      final r = signedRequestFromJson({
        'url': 'https://bucket.test/x?X-Amz-Signature=sig',
        'method': 'put',
        'headers': {'x-amz-checksum-sha256': 'b64'},
        'expiresAt': '2026-12-12T17:01:46.813Z',
      });
      expect(r.method, 'PUT');
      expect(r.headers, {'x-amz-checksum-sha256': 'b64'});
      expect(r.toString(), isNot(contains('Signature')));
    });

    test('a preview with a failed check is not restorable', () {
      final p = previewFromJson(_previewJson(restorable: false));
      expect(p.restorable, isFalse);
      expect(p.failedChecks.single.name, 'checksum');
      expect(p.confirmationPhrase, 'RESTORE br-dev-123456');
      expect(p.backupId, 2);
    });

    test('a preview is not restorable unless the server says true', () {
      final json = _previewJson()..remove('restorable');
      expect(previewFromJson(json).restorable, isFalse);
      final unknown = _previewJson();
      (unknown['checks'] as List)[0]['result'] = 'strange';
      expect(previewFromJson(unknown).checks.first.result, CheckResult.failed);
    });

    test('the application status and a deployment', () {
      final s = appStatusFromJson({
        'manager': 'vercel',
        'branch': 'dev',
        'redeployConfigured': true,
        'latestDeployment': {
          'deploymentId': 1,
          'jobId': 7,
          'state': 'BUILDING',
          'target': 'production',
          'healthStatus': null,
        },
        'cooldownSeconds': 60,
      });
      expect(s.confirmationPhrase, 'REDEPLOY dev');
      expect(s.latestDeployment!.state.isFinal, isFalse);
      expect(s.latestDeployment!.hitProduction, isTrue);
      expect(DeploymentState.fromApi('READY').isFinal, isTrue);
    });

    test('the overview says what can be offered', () {
      SystemOverview o(Map<String, bool> i) => overviewFromJson({
        'integrations': i,
        'retentionDays': 30,
        'backupCount': 2,
        'backupBytes': 24,
        'bucketBytes': null,
      });
      final all = o({
        'neon': true,
        'githubActions': true,
        'objectStorage': true,
        'workerCallback': true,
        'vercelDeployHook': true,
      });
      expect(all.canBackup, isTrue);
      expect(all.canRedeploy, isTrue);
      final partial = o({
        'neon': true,
        'githubActions': true,
        'objectStorage': false,
        'workerCallback': true,
      });
      expect(partial.canBackup, isFalse);
      expect(partial.canRedeploy, isFalse);
      expect(partial.bucketBytes, isNull);
    });
  });

  group('requests', () {
    test('a backup sends its note and idempotency key', () async {
      final a = _Adapter((_) => (status: 202, body: _ok(_job())));
      final job = await _source(a).startBackup('  before the update ', 'key-1');
      expect(job.jobId, 1);
      expect(a.requests.single.method, 'POST');
      expect(a.requests.single.path, '/admin/system/database/backups');
      expect(a.requests.single.headers['Idempotency-Key'], 'key-1');
      expect(a.requests.single.data, {'note': 'before the update'});
    });

    test('an empty note is left out', () async {
      final a = _Adapter((_) => (status: 202, body: _ok(_job())));
      await _source(a).startBackup('   ', 'key-2');
      expect(a.requests.single.data, <String, dynamic>{});
    });

    test('deleting a backup sends the typed id', () async {
      final a = _Adapter((_) => (status: 200, body: _ok(null)));
      await _source(a).deleteBackup(4, 4);
      expect(a.requests.single.method, 'DELETE');
      expect(a.requests.single.path, '/admin/system/database/backups/4');
      expect(a.requests.single.queryParameters, {'confirm': 4});
    });

    test('deleting a recovery point sends the id and a key', () async {
      final a = _Adapter(
        (_) => (status: 200, body: _ok(_job(type: 'RECOVERY_POINT_DELETE'))),
      );
      await _source(a).deleteRecoveryPoint('br-1', 'br-1', 'key-3');
      expect(a.requests.single.queryParameters, {'confirm': 'br-1'});
      expect(a.requests.single.headers['Idempotency-Key'], 'key-3');
    });

    test('a restore carries its source, phrase, password and key', () async {
      final a = _Adapter(
        (_) => (status: 202, body: _ok(_job(type: 'RESTORE_DUMP'))),
      );
      await _source(a).startRestore(
        const RestoreFromBackup(4),
        'RESTORE br-dev-123456',
        'secret',
        'key-4',
      );
      final r = a.requests.single;
      expect(r.path, '/admin/system/database/restore');
      expect(r.headers['Idempotency-Key'], 'key-4');
      expect(r.data, {
        'type': 'BACKUP',
        'backupId': 4,
        'confirmation': 'RESTORE br-dev-123456',
        'password': 'secret',
      });
    });

    test('a point in time is sent in UTC', () async {
      final a = _Adapter((_) => (status: 200, body: _ok(_previewJson())));
      await _source(a)
          .validateRestore(RestoreToTimestamp(DateTime.utc(2026, 12, 12, 9)));
      expect(a.requests.single.path, '/admin/system/database/restore/validate');
      expect(a.requests.single.data, {
        'type': 'TIMESTAMP',
        'timestamp': '2026-12-12T09:00:00.000Z',
      });
      expect(const RestoreFromRecoveryPoint('br-1').toJson(), {
        'type': 'RECOVERY_POINT',
        'recoveryPointId': 'br-1',
      });
    });

    test('the job history filters by type and status', () async {
      final a = _Adapter(
        (_) => (
          status: 200,
          body: _ok({
            'pageNumber': 1,
            'pageSize': 20,
            'totalCount': 1,
            'totalPages': 1,
            'items': [_job()],
          }),
        ),
      );
      final page = await _source(a).jobs(
        const ListParams(),
        type: JobType.backup,
        status: JobStatus.failed,
      );
      expect(page.items.single.jobId, 1);
      expect(a.requests.single.queryParameters['type'], 'BACKUP');
      expect(a.requests.single.queryParameters['status'], 'FAILED');
    });

    test('a redeploy sends the typed phrase', () async {
      final a = _Adapter(
        (_) => (status: 202, body: _ok(_job(type: 'REDEPLOY'))),
      );
      await _source(a).redeploy('REDEPLOY dev', 'key-5');
      expect(a.requests.single.data, {'confirmation': 'REDEPLOY dev'});
    });
  });

  group('errors', () {
    Failure map(int status, Map<String, dynamic> body, {String? retry}) {
      final res = Response<dynamic>(
        requestOptions: RequestOptions(path: '/x'),
        statusCode: status,
        data: body,
        headers: Headers.fromMap({
          if (retry != null) 'retry-after': [retry],
        }),
      );
      return mapError(
        DioException(requestOptions: res.requestOptions, response: res),
      );
    }

    test('the server code is kept on the failure', () {
      final f = map(409, {
        'message': 'A restore is already running',
        'code': 'SYSTEM_RESTORE_IN_PROGRESS',
        'errors': ['Restore job 3 is still QUEUED'],
      });
      expect(f, isA<ConflictFailure>());
      expect(f.code, 'SYSTEM_RESTORE_IN_PROGRESS');
      expect(f.details, ['Restore job 3 is still QUEUED']);
    });

    test('a 422 is a validation failure with its code', () {
      final f = map(422, {
        'message': 'The restore source failed verification',
        'code': 'SYSTEM_BACKUP_INVALID',
        'errors': ['checksum failed'],
      });
      expect(f, isA<ValidationFailure>());
      expect(f.code, 'SYSTEM_BACKUP_INVALID');
    });

    test('a redeploy cooldown keeps its code and wait', () {
      final f = map(429, {
        'message': 'A redeploy was requested a moment ago',
        'code': 'SYSTEM_REDEPLOY_COOLDOWN',
      }, retry: '60');
      expect(f, isA<RateLimitFailure>());
      expect(f.code, 'SYSTEM_REDEPLOY_COOLDOWN');
      expect((f as RateLimitFailure).retryAfterSeconds, 60);
    });

    test(
      'a 503 is service unavailable and an error without a code is null',
      () {
        expect(
          map(503, {
            'message': 'off',
            'code': 'SYSTEM_MANAGEMENT_DISABLED',
          }).code,
          'SYSTEM_MANAGEMENT_DISABLED',
        );
        expect(map(400, {'message': 'Validation failed'}).code, isNull);
      },
    );

    test('a dotted permission is read from a 403 message', () {
      expect(
        permissionFromForbiddenMessage(
          'Your roles do not grant the `system.database.restore` permission.',
        ),
        'system.database.restore',
      );
      expect(
        permissionFromForbiddenMessage(
          'do not grant the `ManageOrders` permission',
        ),
        'ManageOrders',
      );
    });
  });

  group('job polling', () {
    test('stops when the job reaches a final state', () async {
      final repo = _Repo(
        queue: [
          _jobEntity(JobStatus.queued),
          _jobEntity(JobStatus.running),
          _jobEntity(JobStatus.completed),
        ],
      );
      final c = ProviderContainer(
        overrides: [
          systemRepositoryProvider.overrideWithValue(repo),
          jobPollTimingProvider.overrideWithValue(
            const JobPollTiming(
              fast: Duration(milliseconds: 5),
              slow: Duration(milliseconds: 5),
            ),
          ),
        ],
      );
      addTearDown(c.dispose);
      const target = (source: JobSource.job, id: 1);
      final seen = <JobStatus>[];
      final done = Completer<void>();
      c.listen(jobProvider(target), (_, next) {
        final job = next.valueOrNull;
        if (job != null) seen.add(job.status);
        if (next.isLoading == false && job?.status.isFinal == true) {
          if (!done.isCompleted) done.complete();
        }
      }, fireImmediately: true);
      await done.future.timeout(const Duration(seconds: 5));
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(seen, [JobStatus.queued, JobStatus.running, JobStatus.completed]);
      expect(repo.jobCalls, 3, reason: 'no request after the final state');
    });

    test('gives up after the polling window', () async {
      final repo = _Repo(queue: [_jobEntity(JobStatus.running)]);
      final c = ProviderContainer(
        overrides: [
          systemRepositoryProvider.overrideWithValue(repo),
          jobPollTimingProvider.overrideWithValue(
            const JobPollTiming(
              fast: Duration(milliseconds: 5),
              slow: Duration(milliseconds: 5),
              giveUpAfter: Duration(milliseconds: 40),
            ),
          ),
        ],
      );
      addTearDown(c.dispose);
      final sub = c.listen(
        jobProvider((source: JobSource.job, id: 1)),
        (_, _) {},
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final calls = repo.jobCalls;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(repo.jobCalls, calls, reason: 'polling has stopped');
      expect(calls, greaterThan(1));
      sub.close();
    });

    test('the polling delay grows after a minute', () {
      const t = JobPollTiming();
      expect(t.delayAfter(const Duration(seconds: 10)), t.fast);
      expect(t.delayAfter(const Duration(minutes: 2)), t.slow);
    });
  });

  group('bucket transfer', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('bucket_test'));
    tearDown(() => dir.deleteSync(recursive: true));

    final body = utf8.encode('PGDMP pretend dump');
    final good = sha256.convert(body).toString();

    BucketTransfer transfer(_BinaryAdapter a) => BucketTransfer(
      dio: Dio(BaseOptions(validateStatus: (s) => s != null && s < 300))
        ..httpClientAdapter = a,
    );

    const request = SignedRequest(
      url: 'https://bucket.test/backups/x.dump?X-Amz-Signature=sig',
      method: 'GET',
      headers: {},
    );

    test('streams to a file and keeps it when the checksum matches', () async {
      final a = _BinaryAdapter(200, body);
      final file = File('${dir.path}/ok.dump');
      var last = 0;
      await transfer(a).download(
        request,
        file,
        expectedSha256: good.toUpperCase(),
        onProgress: (done, total) => last = done,
      );
      expect(await file.readAsBytes(), body);
      expect(last, body.length);
      final sent = a.requests.single.headers;
      expect(sent.keys.map((k) => k.toLowerCase()), isNot(contains('token')));
      expect(
        sent.keys.map((k) => k.toLowerCase()),
        isNot(contains('deviceid')),
      );
    });

    test('deletes the file when the checksum differs', () async {
      final file = File('${dir.path}/bad.dump');
      await expectLater(
        transfer(_BinaryAdapter(200, body))
            .download(request, file, expectedSha256: 'f' * 64),
        throwsA(isA<FileRejectedFailure>()),
      );
      expect(file.existsSync(), isFalse);
    });

    test('an expired link is reported without the url', () async {
      final file = File('${dir.path}/expired.dump');
      try {
        await transfer(_BinaryAdapter(403, utf8.encode('<Error/>')))
            .download(request, file, expectedSha256: good);
        fail('should throw');
      } on Failure catch (f) {
        expect(f, isA<ConflictFailure>());
        expect(f.message, isNot(contains('bucket.test')));
        expect(f.details.join(), isNot(contains('Signature')));
      }
      expect(file.existsSync(), isFalse);
    });

    test('uploads with exactly the signed headers and length', () async {
      final a = _BinaryAdapter(200, const []);
      await transfer(a).upload(
        const SignedRequest(
          url: 'https://bucket.test/uploads/x.dump?X-Amz-Signature=sig',
          method: 'PUT',
          headers: {'x-amz-checksum-sha256': 'b64'},
        ),
        bytes: Stream.value(body),
        length: body.length,
      );
      final r = a.requests.single;
      expect(r.method, 'PUT');
      expect(r.headers['x-amz-checksum-sha256'], 'b64');
      expect(r.headers[Headers.contentLengthHeader], body.length);
      expect(
        r.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('token')),
      );
    });

    test('a refused checksum on upload says the file did not match', () async {
      expect(
        transfer(_BinaryAdapter(400, utf8.encode('BadDigest'))).upload(
          const SignedRequest(
            url: 'https://b.test/x',
            method: 'PUT',
            headers: {},
          ),
          bytes: Stream.value(body),
          length: body.length,
        ),
        throwsA(isA<FileRejectedFailure>()),
      );
    });

    test('hashing a stream gives its sha256 and length', () async {
      final d = await BucketTransfer.digest(
        Stream.fromIterable([body.sublist(0, 5), body.sublist(5)]),
      );
      expect(d.sha256, good);
      expect(d.length, body.length);
    });
  });

  group('system screen', () {
    Future<void> pump(WidgetTester t, _Repo repo) async {
      t.view.physicalSize = const Size(900, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          overrides: [systemRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: Scaffold(body: SystemScreen())),
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets('says so when system management is switched off', (t) async {
      await pump(
        t,
        _Repo()
          ..overviewFailure = const ServiceUnavailableFailure(
            'off',
            [],
            'SYSTEM_MANAGEMENT_DISABLED',
          ),
      );
      expect(
        find.textContaining('switched off on this server'),
        findsOneWidget,
      );
      expect(find.text('Backups'), findsNothing);
    });

    testWidgets('offers a backup only when the server can make one', (t) async {
      await pump(t, _Repo(canBackup: false));
      await t.tap(find.text('Backups'));
      await t.pumpAndSettle();
      expect(find.text('Back up now'), findsNothing);
      expect(find.text('rs-stationers-20261212.dump'), findsOneWidget);
    });

    testWidgets('lists a ready backup with its actions', (t) async {
      await pump(t, _Repo());
      await t.tap(find.text('Backups'));
      await t.pumpAndSettle();
      expect(find.text('Back up now'), findsOneWidget);
      await t.tap(find.byTooltip('Backup actions'));
      await t.pumpAndSettle();
      expect(find.text('Download'), findsOneWidget);
      expect(find.text('Restore from this…'), findsOneWidget);
      expect(find.text('Delete file'), findsOneWidget);
    });
  });

  group('restore screen', () {
    Future<void> pump(
      WidgetTester t,
      _Repo repo,
      String type,
      String id,
    ) async {
      t.view.physicalSize = const Size(900, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          overrides: [systemRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            home: SystemRestoreScreen(type: type, id: id),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets('shows every consequence and asks for the phrase', (t) async {
      final repo = _Repo();
      await pump(t, repo, 'BACKUP', '2');
      expect(
        find.textContaining('Every table of branch br-dev-123456'),
        findsOneWidget,
      );
      expect(
        find.textContaining('created first, so this can be undone'),
        findsOneWidget,
      );
      expect(
        find.text('Type RESTORE br-dev-123456 to confirm.'),
        findsOneWidget,
      );
      final button = find.widgetWithText(FilledButton, 'Restore the database');
      expect(t.widget<FilledButton>(button).onPressed, isNull);
    });

    testWidgets('restore stays off until phrase and password are given', (
      t,
    ) async {
      final repo = _Repo();
      await pump(t, repo, 'BACKUP', '2');
      final button = find.widgetWithText(FilledButton, 'Restore the database');
      final fields = find.byType(TextField);
      await t.enterText(fields.at(0), 'RESTORE wrong');
      await t.enterText(fields.at(1), 'secret');
      await t.pump();
      expect(t.widget<FilledButton>(button).onPressed, isNull);
      await t.enterText(fields.at(0), 'RESTORE br-dev-123456');
      await t.pump();
      expect(t.widget<FilledButton>(button).onPressed, isNotNull);
      await t.enterText(fields.at(1), '');
      await t.pump();
      expect(t.widget<FilledButton>(button).onPressed, isNull);
    });

    testWidgets('a failed check disables the restore and shows why', (t) async {
      final repo = _Repo(restorable: false);
      await pump(t, repo, 'BACKUP', '2');
      expect(find.textContaining('cannot be restored'), findsOneWidget);
      expect(find.text('Restore the database'), findsNothing);
      expect(find.textContaining('checksum: SHA-256 matches'), findsOneWidget);
    });

    testWidgets('a wrong password is shown on the field and not kept', (
      t,
    ) async {
      final repo = _Repo()
        ..startFailure = const ForbiddenFailure(
          'Your password could not be confirmed',
          [],
          'SYSTEM_REAUTH_FAILED',
        );
      await pump(t, repo, 'BACKUP', '2');
      final fields = find.byType(TextField);
      await t.enterText(fields.at(0), 'RESTORE br-dev-123456');
      await t.enterText(fields.at(1), 'wrong');
      await t.pump();
      await t.tap(find.text('Restore the database'));
      await t.pumpAndSettle();
      expect(find.text('That is not your password.'), findsOneWidget);
      expect(t.widget<TextField>(fields.at(1)).controller!.text, isEmpty);
      expect(repo.restores.single.password, 'wrong');
      expect(repo.restores.single.confirmation, 'RESTORE br-dev-123456');
    });

    testWidgets('a lost connection retries with the same key', (t) async {
      final repo = _Repo()..startFailure = const NetworkFailure();
      await pump(t, repo, 'BACKUP', '2');
      final fields = find.byType(TextField);
      await t.enterText(fields.at(0), 'RESTORE br-dev-123456');
      await t.enterText(fields.at(1), 'secret');
      await t.pump();
      await t.tap(find.text('Restore the database'));
      await t.pumpAndSettle();
      await t.tap(find.text('Restore the database'));
      await t.pumpAndSettle();
      expect(repo.restores, hasLength(2));
      expect(repo.restores[0].key, repo.restores[1].key);
    });

    testWidgets('another failure starts the next try with a new key', (
      t,
    ) async {
      final repo = _Repo()
        ..startFailure = const ConflictFailure(
          'A restore is already running',
          [],
          'SYSTEM_RESTORE_IN_PROGRESS',
        );
      await pump(t, repo, 'BACKUP', '2');
      final fields = find.byType(TextField);
      await t.enterText(fields.at(0), 'RESTORE br-dev-123456');
      await t.enterText(fields.at(1), 'secret');
      await t.pump();
      await t.tap(find.text('Restore the database'));
      await t.pumpAndSettle();
      expect(find.text('A restore is already running'), findsOneWidget);
      await t.tap(find.text('Restore the database'));
      await t.pumpAndSettle();
      expect(repo.restores[0].key, isNot(repo.restores[1].key));
    });
  });
}

SystemJob _jobEntity(JobStatus s) => jobFromJson(_job(status: s.api));

class _Restore {
  _Restore(this.confirmation, this.password, this.key);
  final String confirmation, password, key;
}

class _BinaryAdapter implements HttpClientAdapter {
  _BinaryAdapter(this.status, this.body);
  final int status;
  final List<int> body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromBytes(
      body,
      status,
      headers: {
        Headers.contentLengthHeader: ['${body.length}'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Answers from fixed data; only what the tests above use.
class _Repo extends Fake implements SystemRepository {
  _Repo({this.queue = const [], this.restorable = true, this.canBackup = true});
  final bool canBackup;
  Failure? overviewFailure;
  final List<SystemJob> queue;
  final bool restorable;
  int jobCalls = 0;
  Failure? startFailure;
  final restores = <_Restore>[];

  @override
  Future<Result<SystemOverview>> overview() async => overviewFailure != null
      ? Err(overviewFailure!)
      : Ok(
          overviewFromJson({
            'integrations': {
              'neon': true,
              'githubActions': true,
              'objectStorage': canBackup,
              'workerCallback': true,
              'vercelDeployHook': true,
            },
            'retentionDays': 30,
            'backupCount': 1,
            'backupBytes': 12,
          }),
        );

  @override
  Future<Result<Paged<DbBackup>>> backups(ListParams params) async => Ok(
    Paged(
      items: [
        backupFromJson({
          'backupId': 1,
          'origin': 'GENERATED',
          'status': 'AVAILABLE',
          'filename': 'rs-stationers-20261212.dump',
          'sizeBytes': 12,
          'sha256': 'ab',
          'verified': true,
          'createdAt': '2026-12-12T16:56:46.654Z',
          'expiresAt': '2027-01-11T16:56:46.649Z',
        }),
      ],
      pageNumber: 1,
      pageSize: 20,
      totalCount: 1,
      totalPages: 1,
    ),
  );

  @override
  Future<Result<Paged<SystemJob>>> jobs(
    ListParams params, {
    JobType? type,
    JobStatus? status,
  }) async => Ok(
    const Paged(
      items: [],
      pageNumber: 1,
      pageSize: 20,
      totalCount: 0,
      totalPages: 1,
    ),
  );

  @override
  Future<Result<Paged<RecoveryPoint>>> recoveryPoints(
    ListParams params,
  ) async => Ok(
    const Paged(
      items: [],
      pageNumber: 1,
      pageSize: 20,
      totalCount: 0,
      totalPages: 1,
    ),
  );

  @override
  Future<Result<SystemJob>> job(int id) async {
    final i = jobCalls < queue.length ? jobCalls : queue.length - 1;
    jobCalls++;
    return Ok(queue[i]);
  }

  @override
  Future<Result<RestorePreview>> validateRestore(RestoreSource source) async =>
      Ok(previewFromJson(_previewJson(restorable: restorable)));

  @override
  Future<Result<SystemJob>> startRestore(
    RestoreSource source, {
    required String confirmation,
    required String password,
    required String idempotencyKey,
  }) async {
    restores.add(_Restore(confirmation, password, idempotencyKey));
    final f = startFailure;
    return f == null ? Ok(_jobEntity(JobStatus.queued)) : Err(f);
  }
}
