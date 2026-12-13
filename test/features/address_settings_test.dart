import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/addresses/data/models/address_input_model.dart';
import 'package:rs_sta_admin_app/features/addresses/data/models/address_settings_model.dart';
import 'package:rs_sta_admin_app/features/addresses/domain/entities/address_input.dart';
import 'package:rs_sta_admin_app/features/addresses/domain/entities/address_settings.dart';
import 'package:rs_sta_admin_app/features/addresses/domain/repositories/address_settings_repository.dart';
import 'package:rs_sta_admin_app/features/addresses/presentation/providers/address_settings_providers.dart';
import 'package:rs_sta_admin_app/features/addresses/presentation/screens/address_settings_screen.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';

// The GET response of the API doc.
const _json = <String, dynamic>{
  'addressEmailEnabled': true,
  'addressEmailRequired': false,
  'addressPhoneEnabled': true,
  'addressPhoneRequired': true,
  'addressCountryEnabled': true,
  'addressZipEnabled': true,
  'addressZipRequired': false,
  'addressStreetRequired': true,
  'addressMaxPerCustomer': 10,
};

class _Repo implements AddressSettingsRepository {
  _Repo([this.loaded = _json]);
  final Map<String, dynamic> loaded;
  Result<AddressSettings>? saveResult;
  final saved = <AddressSettings>[];

  @override
  Future<Result<AddressSettings>> load() async =>
      Ok(addressSettingsFromJson(loaded));

  @override
  Future<Result<AddressSettings>> save(AddressSettings s) async {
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
      overrides: [addressSettingsRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: Scaffold(body: AddressSettingsScreen())),
    ),
  );
  await t.pumpAndSettle();
}

SwitchField _switch(WidgetTester t, String label) => t.widget(
  find.ancestor(of: find.text(label), matching: find.byType(SwitchField)),
);

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  test('settings round-trip with all nine keys', () {
    final s = addressSettingsFromJson(_json);
    expect(s.requiresPhone, isTrue);
    expect(s.requiresEmail, isFalse);
    expect(addressSettingsToJson(s), _json);
  });

  test('a hidden field is never required', () {
    final s = AddressSettings.defaults.copyWith(
      addressPhoneEnabled: false,
      addressPhoneRequired: true,
    );
    expect(s.requiresPhone, isFalse);
  });

  group('address body', () {
    const input = AddressInput(
      isDefaultAddress: true,
      addressType: AddressType.office,
      fullName: ' Jane Doe ',
      email: 'jane@example.com',
      phone: '+8801700000000',
      districtId: 14,
      cityId: 6,
      streetAddress: 'House 12, Road 5',
      zipPostalCode: '1216',
    );

    test('matches the documented request body', () {
      expect(addressInputToJson(input, AddressSettings.defaults), {
        'isDefaultAddress': true,
        'addressType': 2,
        'fullName': 'Jane Doe',
        'email': 'jane@example.com',
        'phone': '+8801700000000',
        'districtId': 14,
        'cityId': 6,
        'streetAddress': 'House 12, Road 5',
        'zipPostalCode': '1216',
      });
    });

    test('leaves out hidden fields and never sends old ones', () {
      final body = addressInputToJson(
        input,
        AddressSettings.defaults.copyWith(
          addressEmailEnabled: false,
          addressPhoneEnabled: false,
          addressZipEnabled: false,
        ),
        withDefault: false,
      );
      expect(body.keys, [
        'addressType',
        'fullName',
        'districtId',
        'cityId',
        'streetAddress',
      ]);
      for (final old in ['countryId', 'firstName', 'lastName', 'area']) {
        expect(body.containsKey(old), isFalse);
      }
    });

    test('a district without cities sends cityId null, blanks as null', () {
      final body = addressInputToJson(
        const AddressInput(
          fullName: 'A',
          districtId: 3,
          phone: '  ',
          streetAddress: '',
        ),
        AddressSettings.defaults,
      );
      expect(body.containsKey('cityId'), isTrue);
      expect(body['cityId'], isNull);
      expect(body['phone'], isNull);
      expect(body['streetAddress'], isNull);
    });
  });

  testWidgets('a required switch is locked while its field is hidden', (
    t,
  ) async {
    await _pump(t, _Repo({..._json, 'addressEmailEnabled': false}));
    expect(_switch(t, 'Require email').onChanged, isNull);
    expect(_switch(t, 'Require phone').onChanged, isNotNull);

    await _tap(t, find.text('Show phone'));
    final phone = _switch(t, 'Require phone');
    expect(phone.onChanged, isNull);
    expect(phone.value, isFalse);
  });

  testWidgets('saves every setting', (t) async {
    final repo = _Repo();
    await _pump(t, repo);
    await _tap(t, find.text('Require email'));
    await t.enterText(
      find.widgetWithText(AppTextField, 'Addresses per customer *'),
      '20',
    );
    await _tap(t, find.text('Save'));

    final s = repo.saved.single;
    expect(s.addressEmailRequired, isTrue);
    expect(s.addressMaxPerCustomer, 20);
    expect(addressSettingsToJson(s), hasLength(9));
    expect(find.text('Address settings saved'), findsOneWidget);
  });

  testWidgets('refuses a limit out of range before sending', (t) async {
    final repo = _Repo();
    await _pump(t, repo);
    await t.enterText(
      find.widgetWithText(AppTextField, 'Addresses per customer *'),
      '0',
    );
    await _tap(t, find.text('Save'));
    expect(repo.saved, isEmpty);
    expect(find.text('A whole number from 1 to 50'), findsOneWidget);
  });

  testWidgets("shows each of the server's errors", (t) async {
    final repo = _Repo()
      ..saveResult = const Err(
        ValidationFailure('Validation failed', [
          'addressMaxPerCustomer must not be less than 1',
        ]),
      );
    await _pump(t, repo);
    await _tap(t, find.text('Save'));
    expect(
      find.textContaining('must not be less than 1'),
      findsAtLeastNWidgets(1),
    );
  });
}
