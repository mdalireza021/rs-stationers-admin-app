import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/push/data/datasources/push_remote_data_source.dart';
import 'package:rs_sta_admin_app/features/push/data/models/push_models.dart';
import 'package:rs_sta_admin_app/features/push/domain/entities/push.dart';
import 'package:rs_sta_admin_app/features/push/domain/repositories/push_repository.dart';
import 'package:rs_sta_admin_app/features/push/domain/usecases/push_use_cases.dart';
import 'package:rs_sta_admin_app/features/push/presentation/providers/push_providers.dart';
import 'package:rs_sta_admin_app/features/push/presentation/screens/push_event_form_screen.dart';
import 'package:rs_sta_admin_app/features/push/presentation/screens/push_send_tab.dart';
import 'package:rs_sta_admin_app/features/push/presentation/screens/push_settings_screen.dart';
import 'package:rs_sta_admin_app/features/push/presentation/screens/push_template_form_screen.dart';
import 'package:rs_sta_admin_app/features/push/presentation/widgets/push_widgets.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';

PushNotification _push({
  String status = 'sent',
  int sent = 3,
  int failed = 0,
  int total = 3,
  int remaining = 0,
  String? error,
}) => PushNotification(
  pushNotificationId: 12,
  kind: 'campaign',
  target: 'all',
  status: status,
  title: 'Back to school sale',
  sentCount: sent,
  failedCount: failed,
  totalAudience: total,
  remaining: remaining,
  error: error,
);

PushEventTemplate _event({bool customized = false, String body = 'Hi'}) =>
    PushEventTemplate(
      event: 'shipped',
      title: 'On its way',
      body: body,
      enabled: true,
      customized: customized,
    );

class _Repo implements PushRepository {
  bool enabled = true;
  Failure? templatesFailure;
  PushEventTemplate event = _event();
  int devices = 3;
  Result<PushNotification> sendResult = Ok(_push());
  final continues = <Result<PushNotification>>[];
  final sends = <(PushSendInput, String)>[];
  final savedSettings = <PushSettings>[];
  final savedTemplates = <PushTemplateInput>[];
  int continueCalls = 0;

  @override
  Future<Result<PushSettings>> getSettings() async =>
      Ok(PushSettings(pushEnabled: enabled));

  @override
  Future<Result<PushSettings>> saveSettings(PushSettings s) async {
    savedSettings.add(s);
    enabled = s.pushEnabled;
    return Ok(s);
  }

  @override
  Future<Result<List<PushItemType>>> getItemTypes() async =>
      const Ok(PushItemType.defaults);

  @override
  Future<Result<List<PushEventTemplate>>> getEventTemplates() async =>
      Ok([event]);

  @override
  Future<Result<PushEventTemplate>> saveEventTemplate(
    String e,
    PushEventTemplateInput i,
  ) async => Ok(event);

  @override
  Future<Result<PushEventTemplate>> resetEventTemplate(String e) async =>
      Ok(event = _event());

  @override
  Future<Result<List<PushTemplate>>> getTemplates() async =>
      templatesFailure == null ? const Ok([]) : Err(templatesFailure!);

  @override
  Future<Result<PushTemplate>> getTemplate(int id) =>
      throw UnimplementedError();

  @override
  Future<Result<PushTemplate>> saveTemplate(
    int? id,
    PushTemplateInput input,
  ) async {
    savedTemplates.add(input);
    return Ok(PushTemplate(templateId: id ?? 1, input: input));
  }

  @override
  Future<Result<void>> deleteTemplate(int id) async => const Ok(null);

  @override
  Future<Result<int>> audience(PushSendInput input) async => Ok(devices);

  @override
  Future<Result<PushNotification>> send(PushSendInput input, String key) async {
    sends.add((input, key));
    return sendResult;
  }

  @override
  Future<Result<PushNotification>> continueSend(int id) async {
    continueCalls++;
    return continues.removeAt(0);
  }

  @override
  Future<Result<Paged<PushNotification>>> history(ListParams params) async =>
      const Ok(
        Paged(
          items: [],
          pageNumber: 1,
          pageSize: 20,
          totalCount: 0,
          totalPages: 1,
        ),
      );
}

Future<_Repo> _pump(WidgetTester t, Widget child, {_Repo? repo}) async {
  t.view.physicalSize = const Size(1000, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final r = repo ?? _Repo();
  await t.pumpWidget(
    ProviderScope(
      overrides: [pushRepositoryProvider.overrideWithValue(r)],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/form',
          routes: [
            GoRoute(
              path: '/form',
              builder: (_, _) => Scaffold(body: child),
            ),
            GoRoute(
              path: '/push',
              builder: (_, _) => const Scaffold(body: Text('Push list')),
            ),
          ],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return r;
}

/// Records each request and answers with [reply].
class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);
  final Object reply;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({'success': true, 'message': 'ok', 'data': reply}),
      200,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Finder _badge(String label) => find.descendant(
  of: find.byType(PushStatusBadge),
  matching: find.text(label),
);

PushRemoteDataSource _remote(_Adapter a) => PushRemoteDataSource(
  Dio(BaseOptions(baseUrl: 'https://api.test'))..httpClientAdapter = a,
);

void main() {
  group('placeholders', () {
    test('finds braces that are not one of the allowed names', () {
      expect(
        unknownPlaceholders(
          'Hi {{customerName}}, order {{ordernumber}} {{ total }}',
          orderPushPlaceholders,
        ),
        ['{{ordernumber}}', '{{ total }}'],
      );
      expect(unknownPlaceholders('No braces', orderPushPlaceholders), isEmpty);
      // Campaigns have none at all.
      expect(unknownPlaceholders('{{orderNumber}}'), ['{{orderNumber}}']);
    });
  });

  group('json', () {
    test(
      'send body names the target and drops an itemId the type does not take',
      () {
        final body = pushSendInputToJson(
          const PushSendInput(
            target: PushTarget.customer,
            customerId: 42,
            subscriptionId: 'ignored',
            title: 'T',
            body: 'B',
            itemType: PushItemType.account,
            itemId: 7,
          ),
        );
        expect(body, {
          'target': 'customer',
          'customerId': 42,
          'title': 'T',
          'body': 'B',
          'itemType': 50,
        });
        final product = pushSendInputToJson(
          const PushSendInput(
            target: PushTarget.all,
            title: 'T',
            body: 'B',
            itemType: PushItemType.product,
            itemId: 1001,
          ),
        );
        expect(product['itemId'], 1001);
        expect(product.containsKey('customerId'), isFalse);
      },
    );

    test('reads a send result', () {
      final p = pushNotificationFromJson({
        'pushNotificationId': 12,
        'kind': 'order',
        'target': 'order',
        'targetValue': '42',
        'event': 'shipped',
        'status': 'partial',
        'sentCount': 118,
        'failedCount': 2,
        'totalAudience': 120,
        'remaining': 0,
        'error': 'UNREGISTERED',
        'createdAt': '2026-12-09T12:00:00.000Z',
      });
      expect(p.processed, 120);
      expect(p.isSending, isFalse);
      expect(p.targetLabel, 'Customer #42');
      expect(p.createdAt, DateTime.utc(2026, 12, 9, 12));
    });
  });

  group('remote data source', () {
    test('send carries the Idempotency-Key header', () async {
      final a = _Adapter({
        'pushNotificationId': 1,
        'kind': 'campaign',
        'target': 'all',
        'status': 'sent',
      });
      final p = await _remote(a).send(
        const PushSendInput(target: PushTarget.all, title: 'T', body: 'B'),
        'key-1',
      );
      expect(p.status, 'sent');
      final req = a.requests.single;
      expect(req.method, 'POST');
      expect(req.path, '/admin/push/send');
      expect(req.headers['Idempotency-Key'], 'key-1');
    });

    test(
      'history sends the status and kind filters; continue posts by id',
      () async {
        final a = _Adapter({'items': [], 'pageNumber': 1, 'totalPages': 1});
        await _remote(a).history(
          const ListParams(extra: {'status': 'failed', 'kind': 'campaign'}),
        );
        final q = a.requests.single.queryParameters;
        expect(q['status'], 'failed');
        expect(q['kind'], 'campaign');

        final c = _Adapter({
          'pushNotificationId': 5,
          'kind': 'campaign',
          'target': 'all',
          'status': 'sent',
        });
        await _remote(c).continueSend(5);
        expect(c.requests.single.path, '/admin/push/5/continue');
        expect(c.requests.single.method, 'POST');
      },
    );

    test('audience reads devices', () async {
      final a = _Adapter({'devices': 120});
      final n = await _remote(a).audience(
        const PushSendInput(
          target: PushTarget.subscription,
          subscriptionId: 'tok',
          title: '',
          body: '',
        ),
      );
      expect(n, 120);
      expect(a.requests.single.queryParameters, {
        'target': 'subscription',
        'subscriptionId': 'tok',
      });
    });
  });

  group('drivePushSend', () {
    test('continues until the send is no longer sending', () async {
      final answers = [
        Ok(_push(status: 'sending', sent: 600, total: 900, remaining: 300)),
        Ok(_push(status: 'sent', sent: 900, total: 900)),
      ];
      final seen = <int>[];
      final r = await drivePushSend(
        start: _push(status: 'sending', sent: 300, total: 900, remaining: 600),
        next: (_) async => answers.removeAt(0),
        onProgress: (p) => seen.add(p.processed),
      );
      expect(seen, [600, 900]);
      expect(r.push.status, 'sent');
      expect(r.failure, isNull);
    });

    test('waits longer after each 409 and gives up after three', () async {
      final waits = <Duration>[];
      var calls = 0;
      final r = await drivePushSend(
        start: _push(status: 'sending', remaining: 10),
        next: (_) async {
          calls++;
          return const Err(ConflictFailure('The next batch is being sent'));
        },
        wait: (d) async => waits.add(d),
      );
      expect(waits, const [
        Duration(seconds: 1),
        Duration(seconds: 2),
        Duration(seconds: 4),
      ]);
      expect(calls, 4);
      expect(r.failure, isA<ConflictFailure>());
      expect(r.push.isSending, isTrue);
    });

    test('a 409 then a finished send ends normally', () async {
      final answers = <Result<PushNotification>>[
        const Err(ConflictFailure()),
        Ok(_push()),
      ];
      final r = await drivePushSend(
        start: _push(status: 'sending', remaining: 10),
        next: (_) async => answers.removeAt(0),
        wait: (_) async {},
      );
      expect(r.push.status, 'sent');
      expect(r.failure, isNull);
    });

    test('stops when asked, leaving the send open', () async {
      final r = await drivePushSend(
        start: _push(status: 'sending', remaining: 10),
        next: (_) => throw StateError('not called'),
        stopped: () => true,
      );
      expect(r.stopped, isTrue);
      expect(r.push.isSending, isTrue);
    });
  });

  group('order push form', () {
    testWidgets('warns about an unknown placeholder', (t) async {
      final repo = _Repo()..event = _event(body: 'Order {{ordernumber}}');
      await _pump(t, const PushEventFormScreen(event: 'shipped'), repo: repo);
      expect(find.byKey(const ValueKey('placeholder-warning')), findsOneWidget);
      expect(find.textContaining('{{ordernumber}}'), findsWidgets);
    });

    testWidgets('Reset is offered only for a customized event', (t) async {
      await _pump(t, const PushEventFormScreen(event: 'shipped'));
      expect(find.byTooltip('More actions'), findsNothing);

      final repo = _Repo()..event = _event(customized: true);
      await _pump(t, const PushEventFormScreen(event: 'shipped'), repo: repo);
      await t.tap(find.byTooltip('More actions'));
      await t.pumpAndSettle();
      expect(find.text('Reset to default'), findsOneWidget);
    });
  });

  group('template form', () {
    testWidgets('shows the id field only for a type that needs one', (t) async {
      await _pump(t, const PushTemplateFormScreen());
      expect(find.text('Product id *'), findsNothing);

      await t.tap(find.byKey(const ValueKey('push-item-type-0')));
      await t.pumpAndSettle();
      await t.tap(find.text('Product').last);
      await t.pumpAndSettle();
      expect(find.text('Product id *'), findsOneWidget);

      await t.tap(find.byKey(const ValueKey('push-item-type-10')));
      await t.pumpAndSettle();
      await t.tap(find.text('Account').last);
      await t.pumpAndSettle();
      expect(find.textContaining(' id *'), findsNothing);
    });
  });

  group('settings', () {
    testWidgets('saves the switch', (t) async {
      final repo = _Repo()..enabled = false;
      await _pump(t, const PushSettingsScreen(), repo: repo);
      await t.tap(find.text('Send push notifications'));
      await t.pumpAndSettle();
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(repo.savedSettings.single.pushEnabled, isTrue);
      expect(find.text('Push settings saved'), findsOneWidget);
    });
  });

  group('send', () {
    Future<void> fill(WidgetTester t) async {
      await t.enterText(find.widgetWithText(AppTextField, 'Title *'), 'Sale');
      await t.enterText(
        find.widgetWithText(AppTextField, 'Message *'),
        'Up to 30% off',
      );
      await t.pumpAndSettle();
    }

    Finder dialogButton(String label) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(label),
    );

    testWidgets('templates that cannot be read leave the form usable', (
      t,
    ) async {
      final repo = _Repo()..templatesFailure = const NetworkFailure();
      await _pump(t, const PushSendTab(), repo: repo);
      expect(t.takeException(), isNull);
      expect(find.text('Start from a template'), findsOneWidget);
    });

    testWidgets('the button is off while push is turned off', (t) async {
      final repo = _Repo()..enabled = false;
      await _pump(t, const PushSendTab(), repo: repo);
      expect(find.text('Push is turned off'), findsOneWidget);
      final button = t.widget<FilledButton>(
        find.ancestor(
          of: find.text('Push is turned off'),
          matching: find.byType(FilledButton),
        ),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('confirms the audience, sends once and follows the batches', (
      t,
    ) async {
      final repo = _Repo()
        ..devices = 900
        ..sendResult = Ok(
          _push(status: 'sending', sent: 300, total: 900, remaining: 600),
        )
        ..continues.addAll([
          Ok(_push(status: 'sending', sent: 600, total: 900, remaining: 300)),
          Ok(
            _push(
              status: 'partial',
              sent: 898,
              failed: 2,
              total: 900,
              error: 'UNREGISTERED',
            ),
          ),
        ]);
      await _pump(t, const PushSendTab(), repo: repo);
      await fill(t);

      await t.tap(find.text('Send'));
      await t.pumpAndSettle();
      expect(
        find.text(
          'This will reach 900 devices (all devices). It cannot be recalled.',
        ),
        findsOneWidget,
      );
      await t.tap(dialogButton('Send'));
      await t.pumpAndSettle();

      expect(repo.sends, hasLength(1));
      final (input, key) = repo.sends.single;
      expect(input.title, 'Sale');
      expect(input.target, PushTarget.all);
      expect(key, isNotEmpty);
      expect(repo.continueCalls, 2);
      expect(_badge('Partly sent'), findsOneWidget);
      expect(find.textContaining('UNREGISTERED'), findsOneWidget);
    });

    testWidgets('a lost connection retries with the same key', (t) async {
      final repo = _Repo()..sendResult = const Err(NetworkFailure());
      await _pump(t, const PushSendTab(), repo: repo);
      await fill(t);

      await t.tap(find.text('Send'));
      await t.pumpAndSettle();
      await t.tap(dialogButton('Send'));
      await t.pumpAndSettle();
      expect(find.text('Try again'), findsOneWidget);

      repo.sendResult = Ok(_push());
      await t.tap(find.text('Try again'));
      await t.pumpAndSettle();
      // No second audience confirmation, and the same key.
      expect(repo.sends, hasLength(2));
      expect(repo.sends[0].$2, repo.sends[1].$2);
      expect(_badge('Sent'), findsOneWidget);
    });

    testWidgets('a failed send shows the reason', (t) async {
      final repo = _Repo()
        ..sendResult = Ok(
          _push(status: 'failed', sent: 0, error: 'PUSH_UNAVAILABLE'),
        );
      await _pump(t, const PushSendTab(), repo: repo);
      await fill(t);
      await t.tap(find.text('Send'));
      await t.pumpAndSettle();
      await t.tap(dialogButton('Send'));
      await t.pumpAndSettle();
      expect(_badge('Failed'), findsOneWidget);
      expect(
        find.textContaining('No Firebase service account'),
        findsOneWidget,
      );
    });

    testWidgets('no devices: nothing is sent', (t) async {
      final repo = _Repo()..devices = 0;
      await _pump(t, const PushSendTab(), repo: repo);
      await fill(t);
      await t.tap(find.text('Send'));
      await t.pumpAndSettle();
      expect(find.text('No devices'), findsOneWidget);
      await t.tap(dialogButton('OK'));
      await t.pumpAndSettle();
      expect(repo.sends, isEmpty);
    });
  });
}
