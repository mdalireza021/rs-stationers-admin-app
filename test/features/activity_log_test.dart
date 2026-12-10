import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/permissions.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/activity_log/data/models/activity_log_entry_model.dart';
import 'package:rs_sta_admin_app/features/activity_log/domain/entities/activity_log_entry.dart';
import 'package:rs_sta_admin_app/features/activity_log/domain/repositories/activity_log_repository.dart';
import 'package:rs_sta_admin_app/features/activity_log/presentation/providers/activity_log_providers.dart';
import 'package:rs_sta_admin_app/features/activity_log/presentation/screens/activity_log_detail_screen.dart';
import 'package:rs_sta_admin_app/features/activity_log/presentation/screens/activity_log_screen.dart';

Map<String, dynamic> _json({Object? admin = 'default'}) => {
  'activityLogId': 31,
  'customerId': 1,
  'permission': 'ManageOrders',
  'summary': 'Mark an order shipped',
  'method': 'POST',
  'route': '/api/v1/admin/orders/:orderId/ship',
  'params': {'orderId': '7'},
  'query': {},
  'ipAddress': '203.0.113.7',
  'createdAt': '2026-12-09T10:00:00.000Z',
  if (admin == 'default')
    'admin': {
      'customerId': 1,
      'email': 'owner@example.com',
      'firstName': 'Rahim',
      'lastName': 'Uddin',
    }
  else
    'admin': admin,
};

class _Denied extends DeniedPermissions {
  @override
  Set<String> build() => const {'ManageActivityLog'};
}

class _FakeRepo implements ActivityLogRepository {
  _FakeRepo(this.detail);
  final Result<ActivityLogDetail> detail;
  int listCalls = 0;
  int clearCalls = 0;

  @override
  Future<Result<Paged<ActivityLogEntry>>> getActivityLog(ListParams p) async {
    listCalls++;
    return Ok(
      Paged(
        items: [ActivityLogEntryModel.fromJson(_json())],
        pageNumber: 1,
        pageSize: 20,
        totalCount: 42,
        totalPages: 1,
      ),
    );
  }

  @override
  Future<Result<ActivityLogDetail>> getActivityLogEntry(int id) async => detail;

  @override
  Future<Result<int>> clearActivityLog() async {
    clearCalls++;
    return const Ok(42);
  }
}

ActivityLogDetail _detail(Object? admin) =>
    ActivityLogDetailModel.fromJson(_json(admin: admin));

Future<void> _open(
  WidgetTester t,
  _FakeRepo repo, {
  bool tapRow = true,
  bool denied = false,
}) async {
  final router = GoRouter(
    initialLocation: '/activity',
    routes: [
      GoRoute(
        path: '/activity',
        builder: (_, _) => const Scaffold(body: ActivityLogScreen()),
      ),
      GoRoute(
        path: '/activity/:id',
        builder: (_, s) => ActivityLogDetailScreen(
          activityLogId: 31,
          entry: s.extra as ActivityLogEntry?,
        ),
      ),
    ],
  );
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        activityLogRepositoryProvider.overrideWithValue(repo),
        if (denied) deniedPermissionsProvider.overrideWith(_Denied.new),
      ],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await t.pumpAndSettle();
  if (tapRow) {
    await t.tap(find.text('Mark an order shipped').first);
    await t.pumpAndSettle();
  }
}

void main() {
  test('parses params, query and a missing admin', () {
    final d = _detail(null);
    expect(d.admin, isNull);
    expect(d.params, {'orderId': '7'});
    final n = _detail({
      'customerId': 1,
      'email': null,
      'firstName': null,
      'lastName': null,
    });
    expect(n.admin!.fullName, isNull);
    expect(_detail('default').admin!.fullName, 'Rahim Uddin');
  });

  testWidgets('details show the administrator', (t) async {
    await _open(t, _FakeRepo(Ok(_detail('default'))));
    expect(find.text('Rahim Uddin\nowner@example.com\n#1'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.byTooltip('Open'), findsOneWidget);
  });

  testWidgets('a deleted admin account is named by ID', (t) async {
    await _open(t, _FakeRepo(Ok(_detail(null))));
    expect(find.text('Deleted account (#1)'), findsOneWidget);
  });

  testWidgets('an admin without name or email still shows', (t) async {
    await _open(
      t,
      _FakeRepo(
        Ok(
          _detail({
            'customerId': 1,
            'email': null,
            'firstName': null,
            'lastName': null,
          }),
        ),
      ),
    );
    expect(find.text('No name\nNo email\n#1'), findsOneWidget);
  });

  testWidgets('a cleared entry goes back and reloads the list', (t) async {
    final repo = _FakeRepo(const Err(NotFoundFailure()));
    await _open(t, repo);
    expect(find.byType(ActivityLogDetailScreen), findsNothing);
    expect(find.text('This entry no longer exists.'), findsOneWidget);
    expect(repo.listCalls, 2);
  });

  testWidgets('a failed details call keeps the entry and offers a retry', (
    t,
  ) async {
    await _open(t, _FakeRepo(const Err(NetworkFailure())));
    expect(t.takeException(), isNull);
    expect(find.text('Could not load'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('Clear all asks first, and cancel deletes nothing', (t) async {
    final repo = _FakeRepo(Ok(_detail('default')));
    await _open(t, repo, tapRow: false);
    await t.tap(find.byTooltip('Clear all'));
    await t.pumpAndSettle();
    expect(find.textContaining('Delete all 42 entries?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(repo.clearCalls, 0);
  });

  testWidgets('confirming clears once and reloads the list', (t) async {
    final repo = _FakeRepo(Ok(_detail('default')));
    await _open(t, repo, tapRow: false);
    await t.tap(find.byTooltip('Clear all'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete all'));
    await t.pumpAndSettle();
    expect(repo.clearCalls, 1);
    expect(repo.listCalls, 2);
    expect(find.text('Deleted 42 entries'), findsOneWidget);
  });

  testWidgets('Clear all is hidden without the permission', (t) async {
    await _open(
      t,
      _FakeRepo(Ok(_detail('default'))),
      tapRow: false,
      denied: true,
    );
    expect(find.text('Clear all'), findsNothing);
    expect(find.byTooltip('Clear all'), findsNothing);
  });
}
