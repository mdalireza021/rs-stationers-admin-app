import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/manufacturers/data/models/manufacturer_detail_model.dart';
import 'package:rs_sta_admin_app/features/manufacturers/domain/entities/manufacturer_detail.dart';
import 'package:rs_sta_admin_app/features/manufacturers/domain/entities/manufacturer_summary.dart';
import 'package:rs_sta_admin_app/features/manufacturers/domain/repositories/manufacturers_repository.dart';
import 'package:rs_sta_admin_app/features/manufacturers/presentation/providers/manufacturers_providers.dart';
import 'package:rs_sta_admin_app/features/manufacturers/presentation/screens/manufacturer_form_screen.dart';

class _Repo implements ManufacturersRepository {
  Result<ManufacturerDetail>? saveResult;
  final saved = <(int?, ManufacturerInput)>[];
  final deleted = <int>[];

  @override
  Future<Result<ManufacturerDetail>> getManufacturer(int id) async => Ok(
    manufacturerDetailFromJson({
      'manufacturerId': id,
      'name': 'Matador',
      'seName': 'matador',
      'description': '<p>Pens</p>',
      'pictureUrl': null,
      'published': false,
      'displayOrder': 3,
    }),
  );

  @override
  Future<Result<ManufacturerDetail>> saveManufacturer(
    int? id,
    ManufacturerInput input,
  ) async {
    saved.add((id, input));
    return saveResult ??
        Ok(ManufacturerDetail(manufacturerId: id ?? 9, input: input));
  }

  @override
  Future<Result<void>> deleteManufacturer(int id) async {
    deleted.add(id);
    return const Ok(null);
  }

  @override
  Future<Result<List<ManufacturerSummary>>> getManufacturers() async =>
      const Ok([]);
}

Future<_Repo> _pump(WidgetTester t, {int? id}) async {
  t.view.physicalSize = const Size(900, 2000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = _Repo();
  await t.pumpWidget(
    ProviderScope(
      overrides: [manufacturersRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/form',
          routes: [
            GoRoute(
              path: '/form',
              builder: (_, _) => ManufacturerFormScreen(manufacturerId: id),
            ),
            GoRoute(
              path: '/manufacturers',
              builder: (_, _) => const Scaffold(body: Text('Brand list')),
            ),
          ],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('name is required', (t) async {
    final repo = await _pump(t);
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);
    expect(repo.saved, isEmpty);
  });

  testWidgets('creating sends the defaults and returns to the list', (t) async {
    final repo = await _pump(t);
    await t.enterText(find.widgetWithText(TextFormField, 'Name *'), 'Camlin');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final (id, input) = repo.saved.single;
    expect(id, isNull);
    expect(input.name, 'Camlin');
    expect(input.seName, isNull);
    expect(input.published, isTrue);
    expect(find.text('Brand list'), findsOneWidget);
  });

  testWidgets('editing loads the brand and saves changes', (t) async {
    final repo = await _pump(t, id: 4);
    expect(find.text('Edit brand'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextFormField, 'Display order'), '7');
    await t.tap(find.byType(Switch));
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    final (id, input) = repo.saved.single;
    expect(id, 4);
    expect(input.name, 'Matador');
    expect(input.description, '<p>Pens</p>');
    expect(input.displayOrder, 7);
    expect(input.published, isTrue); // was hidden, switched on
  });

  testWidgets('a slug conflict is shown and the form stays', (t) async {
    final repo = await _pump(t);
    repo.saveResult = const Err(
      ConflictFailure('Conflict.', ['The slug "camlin" is already used.']),
    );
    await t.enterText(find.widgetWithText(TextFormField, 'Name *'), 'Camlin');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.textContaining('already used'), findsOneWidget);
    expect(find.text('New brand'), findsOneWidget);
  });

  testWidgets('deleting asks first, then removes it', (t) async {
    final repo = await _pump(t, id: 4);
    await t.tap(find.byType(PopupMenuButton<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete').last);
    await t.pumpAndSettle();
    expect(repo.deleted, isEmpty);
    await t.tap(find.widgetWithText(FilledButton, 'Delete'));
    await t.pumpAndSettle();
    expect(repo.deleted, [4]);
    expect(find.text('Brand list'), findsOneWidget);
  });
}
