import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/settings/data/models/store_settings_model.dart';
import 'package:rs_sta_admin_app/features/settings/domain/entities/store_settings.dart';
import 'package:rs_sta_admin_app/features/settings/domain/repositories/settings_repository.dart';
import 'package:rs_sta_admin_app/features/settings/presentation/providers/settings_providers.dart';
import 'package:rs_sta_admin_app/features/settings/presentation/screens/settings_screen.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';

// The GET response of the API doc.
const _json = <String, dynamic>{
  'orderMinimumSubtotal': 300.0,
  'freeShippingOverAmount': 2000.0,
  'anonymousCheckoutAllowed': false,
  'codAdditionalFee': 0.0,
};

class _Repo implements SettingsRepository {
  _Repo([this.loaded = _json]);
  final Map<String, dynamic> loaded;
  Result<StoreSettings>? saveResult;
  final saved = <StoreSettings>[];

  @override
  Future<Result<StoreSettings>> getSettings() async =>
      Ok(StoreSettingsModel.fromJson(loaded));

  @override
  Future<Result<StoreSettings>> saveSettings(StoreSettings s) async {
    saved.add(s);
    return saveResult ?? Ok(s);
  }
}

Future<void> _pump(WidgetTester t, _Repo repo) async {
  t.view.physicalSize = const Size(900, 2000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: Scaffold(body: SettingsScreen())),
    ),
  );
  await t.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(AppTextField, label);

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _save(WidgetTester t) =>
    _tap(t, find.widgetWithText(FilledButton, 'Save'));

void main() {
  test('round-trips all four keys, free delivery off as null', () {
    expect(storeSettingsToJson(StoreSettingsModel.fromJson(_json)), _json);
    final off = {..._json, 'freeShippingOverAmount': null};
    final body = storeSettingsToJson(StoreSettingsModel.fromJson(off));
    expect(body.containsKey('freeShippingOverAmount'), isTrue);
    expect(body['freeShippingOverAmount'], isNull);
  });

  testWidgets('shows what the server holds and saves every value', (t) async {
    final repo = _Repo();
    await _pump(t, repo);
    expect(find.text('300'), findsOneWidget);
    expect(find.text('2000'), findsOneWidget);

    await t.enterText(_field('Minimum order (tk) *'), '450.5');
    await t.enterText(_field('Cash on delivery fee (tk) *'), '20');
    await _tap(t, find.text('Allow guest checkout'));
    await _save(t);

    final s = repo.saved.single;
    expect(s.orderMinimumSubtotal, 450.5);
    expect(s.freeShippingOverAmount, 2000);
    expect(s.anonymousCheckoutAllowed, isTrue);
    expect(s.codAdditionalFee, 20);
    expect(find.text('Store settings saved'), findsOneWidget);
  });

  testWidgets('free delivery switched off saves null', (t) async {
    final repo = _Repo();
    await _pump(t, repo);
    await _tap(t, find.text('Free delivery over an amount'));
    expect(_field('Amount (tk) *'), findsNothing);
    await _save(t);
    expect(repo.saved.single.freeShippingOverAmount, isNull);
  });

  testWidgets('switching free delivery on asks for an amount', (t) async {
    final repo = _Repo({..._json, 'freeShippingOverAmount': null});
    await _pump(t, repo);
    expect(_field('Amount (tk) *'), findsNothing);

    await _tap(t, find.text('Free delivery over an amount'));
    await _save(t);
    expect(repo.saved, isEmpty);
    expect(find.text('Required'), findsOneWidget);

    // The "check the fields" message covers the button for 6 seconds.
    await t.pump(const Duration(seconds: 7));
    await t.pumpAndSettle();
    await t.enterText(_field('Amount (tk) *'), '0');
    await _save(t);
    expect(repo.saved.single.freeShippingOverAmount, 0);
  });

  testWidgets('refuses negative, too large and 3-decimal amounts', (t) async {
    final repo = _Repo();
    await _pump(t, repo);
    await t.enterText(_field('Minimum order (tk) *'), '-1');
    await t.enterText(_field('Cash on delivery fee (tk) *'), '10.125');
    await t.enterText(_field('Amount (tk) *'), '10000001');
    await _save(t);

    expect(repo.saved, isEmpty);
    expect(find.text('Not below 0'), findsOneWidget);
    expect(find.text('At most 2 decimal places'), findsOneWidget);
    expect(find.text('Not above 10000000'), findsOneWidget);
  });

  testWidgets("shows the server's errors on the field", (t) async {
    final repo = _Repo()
      ..saveResult = const Err(
        ValidationFailure('Validation failed', [
          'codAdditionalFee must not be less than 0',
        ]),
      );
    await _pump(t, repo);
    await _save(t);
    expect(
      find.textContaining('codAdditionalFee must not be less than 0'),
      findsAtLeastNWidgets(1),
    );
    expect(find.text('Store settings saved'), findsNothing);
  });
}
