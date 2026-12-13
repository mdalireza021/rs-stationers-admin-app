import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/mobile_config/data/models/mobile_config_model.dart';
import 'package:rs_sta_admin_app/features/mobile_config/domain/entities/mobile_config.dart';
import 'package:rs_sta_admin_app/features/mobile_config/domain/repositories/mobile_config_repository.dart';
import 'package:rs_sta_admin_app/features/mobile_config/presentation/providers/mobile_config_providers.dart';
import 'package:rs_sta_admin_app/features/mobile_config/presentation/screens/mobile_config_screen.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';

const _appJson = <String, dynamic>{
  'showHomepageSlider': true,
  'sliderAutoPlay': true,
  'sliderAutoPlayTimeout': 5,
  'showFeaturedProducts': true,
  'showBestsellersOnHomepage': false,
  'showHomepageCategoryProducts': true,
  'showManufacturers': true,
  'allowCustomersToUploadAvatars': false,
  'androidVersion': '5.0.0',
  'androidForceUpdate': false,
  'playStoreUrl': '',
  'iosVersion': '1.0.0',
  'iosForceUpdate': true,
  'appStoreUrl': '',
  'logoUrl': '',
  'countryCode': '',
};

const _storeJson = <String, dynamic>{
  'shoppingCartEnabled': true,
  'wishlistEnabled': true,
  'storeClosed': false,
  'returnPolicy': '7-day easy return',
};

class _Repo implements MobileConfigRepository {
  _Repo({this.withStore = true, this.app = _appJson});
  final bool withStore;
  final Map<String, dynamic> app;
  Result<void> saveResult = const Ok(null);
  final saved = <MobileConfig>[];

  @override
  Future<Result<MobileConfig>> load() async => Ok(
    MobileConfig(
      appLandingFromJson(app),
      withStore ? storeSwitchesFromJson(_storeJson) : null,
    ),
  );

  @override
  Future<Result<void>> save(MobileConfig config) async {
    saved.add(config);
    return saveResult;
  }
}

Future<void> _pump(WidgetTester t, _Repo repo) async {
  t.view.physicalSize = const Size(900, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [mobileConfigRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: Scaffold(body: MobileConfigScreen())),
    ),
  );
  await t.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(AppTextField, label);

Future<void> _tap(WidgetTester t, Finder finder) async {
  await t.ensureVisible(finder);
  await t.pumpAndSettle();
  await t.tap(finder);
  await t.pumpAndSettle();
}

Future<void> _save(WidgetTester t) =>
    _tap(t, find.widgetWithText(FilledButton, 'Save'));

void main() {
  test('the saved body has every field the server requires', () {
    expect(appLandingToJson(appLandingFromJson(_appJson)), _appJson);
    expect(storeSwitchesToJson(storeSwitchesFromJson(_storeJson)), _storeJson);
  });

  testWidgets('shows what the server holds and saves the changes', (t) async {
    final repo = _Repo();
    await _pump(t, repo);
    expect(find.text('5.0.0'), findsOneWidget);

    await t.enterText(_field('Country code'), ' bd ');
    await t.enterText(_field('Logo URL'), 'https://cdn.test/logo.png');
    await _tap(t, find.text('Wishlist'));
    await _save(t);

    final config = repo.saved.single;
    expect(config.app.countryCode, 'BD');
    expect(config.app.logoUrl, 'https://cdn.test/logo.png');
    expect(config.app.androidVersion, '5.0.0');
    expect(config.store!.wishlistEnabled, isFalse);
    expect(config.store!.returnPolicy, '7-day easy return');
    expect(find.text('Configuration saved'), findsOneWidget);
  });

  testWidgets('does not send values the server would refuse', (t) async {
    final repo = _Repo();
    await _pump(t, repo);

    await t.enterText(_field('Latest Android version'), 'v6');
    await t.enterText(_field('Play Store URL'), 'http://play.test/rs');
    await t.enterText(_field('Seconds between slides'), '0');
    await t.enterText(_field('Country code'), 'Bangladesh');
    await _save(t);

    expect(repo.saved, isEmpty);
    expect(find.text('Use a version like 5.0.0'), findsOneWidget);
    expect(
      find.text('Use an https:// address, or leave empty'),
      findsOneWidget,
    );
    expect(find.text('A whole number from 1 to 60'), findsOneWidget);
    expect(find.text('Use +880, BD, or leave empty'), findsOneWidget);
  });

  testWidgets('asks before forcing an update or closing the store', (t) async {
    final repo = _Repo();
    await _pump(t, repo);

    await _tap(t, find.text('Force Android update'));
    await _tap(t, find.text('Store closed'));
    await _save(t);
    expect(
      find.textContaining('Android apps older than 5.0.0'),
      findsOneWidget,
    );
    expect(find.textContaining('nobody can place an order'), findsOneWidget);
    // iOS already forced updates, and nothing about it changes.
    expect(find.textContaining('iOS apps older than'), findsNothing);

    await _tap(t, find.text('Cancel'));
    expect(repo.saved, isEmpty);

    await _save(t);
    await _tap(
      t,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Save'),
      ),
    );
    expect(repo.saved.single.store!.storeClosed, isTrue);
  });

  testWidgets('turns on customer avatar uploads', (t) async {
    final repo = _Repo();
    await _pump(t, repo);

    await _tap(t, find.text('Customers can upload avatars'));
    await _save(t);

    final body = appLandingToJson(repo.saved.single.app);
    expect(body['allowCustomersToUploadAvatars'], isTrue);
  });

  testWidgets('sends the avatar setting as off when the server lacks it', (
    t,
  ) async {
    final repo = _Repo(
      app: {..._appJson}..remove('allowCustomersToUploadAvatars'),
    );
    await _pump(t, repo);

    await _save(t);

    final body = appLandingToJson(repo.saved.single.app);
    expect(body['allowCustomersToUploadAvatars'], isFalse);
  });

  testWidgets('leaves out a country code the server does not have', (t) async {
    final repo = _Repo(app: {..._appJson}..remove('countryCode'));
    await _pump(t, repo);
    expect(_field('Country code'), findsNothing);

    await _save(t);

    expect(
      appLandingToJson(repo.saved.single.app).containsKey('countryCode'),
      isFalse,
    );
  });

  testWidgets('writes the store switches only when one changed', (t) async {
    final repo = _Repo();
    await _pump(t, repo);

    // The "saved" message covers the button until it times out.
    Future<void> saveAndWait() async {
      await _save(t);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    }

    await saveAndWait();
    expect(repo.saved.last.store, isNull);

    await _tap(t, find.text('Wishlist'));
    await saveAndWait();
    expect(repo.saved.last.store!.wishlistEnabled, isFalse);

    await saveAndWait();
    expect(repo.saved, hasLength(3));
    expect(repo.saved.last.store, isNull);
  });

  testWidgets('saves the return policy and keeps the switches', (t) async {
    final repo = _Repo();
    await _pump(t, repo);
    expect(find.text('7-day easy return'), findsOneWidget);

    await t.enterText(_field('Return policy'), '  14-day returns  ');
    await _save(t);

    final store = repo.saved.single.store!;
    expect(store.returnPolicy, '14-day returns');
    expect(store.shoppingCartEnabled, isTrue);
    expect(store.wishlistEnabled, isTrue);
    expect(store.storeClosed, isFalse);
  });

  testWidgets('a cleared return policy is sent as null', (t) async {
    final repo = _Repo();
    await _pump(t, repo);

    await t.enterText(_field('Return policy'), '   ');
    await _save(t);

    final store = repo.saved.single.store!;
    expect(store.returnPolicy, isNull);
    expect(storeSwitchesToJson(store), containsPair('returnPolicy', null));
  });

  testWidgets('refuses a return policy over 200 characters', (t) async {
    final repo = _Repo();
    await _pump(t, repo);

    // maxLength stops typing past 200, so set the text directly.
    final field = t.widget<AppTextField>(_field('Return policy'));
    field.controller.text = 'x' * 201;
    await _save(t);

    expect(repo.saved, isEmpty);
    expect(find.text('At most 200 characters'), findsOneWidget);
  });

  testWidgets("shows the server's reasons when a save fails", (t) async {
    final repo = _Repo()
      ..saveResult = const Err(
        ValidationFailure('Validation failed', [
          'logoUrl must be an https URL',
        ]),
      );
    await _pump(t, repo);

    await _save(t);

    expect(find.text('Validation failed'), findsOneWidget);
    expect(find.text('• logoUrl must be an https URL'), findsOneWidget);
    expect(find.text('Configuration saved'), findsNothing);
  });

  testWidgets('leaves out store switches the account cannot manage', (t) async {
    final repo = _Repo(withStore: false);
    await _pump(t, repo);
    expect(find.text('Store switches'), findsNothing);

    await _save(t);

    expect(repo.saved.single.store, isNull);
  });
}
