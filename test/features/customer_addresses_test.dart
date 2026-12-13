import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/api/paged.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/files/domain/exported_file.dart';
import 'package:rs_sta_admin_app/core/files/domain/picked_file.dart';
import 'package:rs_sta_admin_app/core/files/domain/transfer_control.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/directory_import_result.dart';
import 'package:rs_sta_admin_app/features/addresses/data/models/address_input_model.dart';
import 'package:rs_sta_admin_app/features/addresses/domain/entities/address_input.dart';
import 'package:rs_sta_admin_app/features/addresses/domain/entities/address_settings.dart';
import 'package:rs_sta_admin_app/features/addresses/domain/repositories/address_settings_repository.dart';
import 'package:rs_sta_admin_app/features/addresses/presentation/providers/address_settings_providers.dart';
import 'package:rs_sta_admin_app/features/customers/data/models/customer_address_model.dart';
import 'package:rs_sta_admin_app/features/customers/data/models/customer_detail_model.dart';
import 'package:rs_sta_admin_app/features/customers/domain/entities/customer_address.dart';
import 'package:rs_sta_admin_app/features/customers/domain/entities/customer_detail.dart';
import 'package:rs_sta_admin_app/features/customers/domain/entities/customer_summary.dart';
import 'package:rs_sta_admin_app/features/customers/domain/repositories/customers_repository.dart';
import 'package:rs_sta_admin_app/features/customers/presentation/providers/customers_providers.dart';
import 'package:rs_sta_admin_app/features/customers/presentation/screens/customer_address_form_screen.dart';
import 'package:rs_sta_admin_app/features/customers/presentation/screens/customer_detail_screen.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/district_detail.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/place_input.dart';
import 'package:rs_sta_admin_app/features/directory/data/models/city_model.dart';
import 'package:rs_sta_admin_app/features/directory/data/models/district_summary_model.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/city.dart';
import 'package:rs_sta_admin_app/features/directory/domain/entities/district_summary.dart';
import 'package:rs_sta_admin_app/features/directory/domain/repositories/directory_repository.dart';
import 'package:rs_sta_admin_app/features/directory/presentation/providers/directory_providers.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';

// The response of the API doc's POST example.
const _office = <String, dynamic>{
  'addressId': 2,
  'isDefaultAddress': true,
  'addressType': 2,
  'fullName': 'Jane Doe',
  'streetAddress': 'House 12, Road 5',
  'email': 'jane@example.com',
  'phone': '+8801700000000',
  'districtId': 14,
  'cityId': 6,
  'zipPostalCode': '1216',
  'createdAt': '2026-12-08T07:19:58.927Z',
};

// An old address the store no longer required a phone or street for.
const _home = <String, dynamic>{
  'addressId': 3,
  'isDefaultAddress': false,
  'addressType': 1,
  'fullName': 'Jane D',
  'streetAddress': null,
  'email': null,
  'phone': null,
  'districtId': 3,
  'cityId': null,
  'zipPostalCode': null,
  'createdAt': '2026-12-08T08:00:00.000Z',
};

Map<String, dynamic> _customer(List<Map<String, dynamic>> addresses) => {
  'customerId': 1,
  'email': 'jane@example.com',
  'fullName': 'Jane Doe',
  'phone': '+8801700000000',
  'roles': ['Registered'],
  'active': true,
  'lockedOut': false,
  'deleted': false,
  'createdAt': '2026-11-02T08:15:00.000Z',
  'addresses': addresses,
};

class _Customers implements CustomersRepository {
  _Customers([List<Map<String, dynamic>>? addresses])
    : addresses = addresses ?? [_office, _home];
  List<Map<String, dynamic>> addresses;
  Result<CustomerAddress>? saveResult;
  final saved = <(int?, Map<String, dynamic>)>[];
  final deleted = <int>[];
  var loads = 0;

  @override
  Future<Result<CustomerDetail>> getCustomer(int id) async {
    loads++;
    return Ok(customerDetailFromJson(_customer(addresses)));
  }

  @override
  Future<Result<CustomerAddress>> saveAddress(
    int customerId,
    AddressInput address,
    AddressSettings settings, {
    int? addressId,
  }) async {
    saved.add((addressId, addressInputToJson(address, settings)));
    return saveResult ?? Ok(customerAddressFromJson(_office));
  }

  @override
  Future<Result<void>> deleteAddress(int customerId, int addressId) async {
    deleted.add(addressId);
    return const Ok(null);
  }

  @override
  Future<Result<Paged<CustomerSummary>>> getCustomers(ListParams params) =>
      throw UnimplementedError();
}

class _Directory implements DirectoryRepository {
  @override
  Future<Result<DistrictDetail>> getDistrict(int districtId) =>
      throw UnimplementedError();

  @override
  Future<Result<DistrictDetail>> saveDistrict(int? id, PlaceInput input) =>
      throw UnimplementedError();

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

  _Directory({this.forbidden = false});
  final bool forbidden;

  static final _districts = [
    for (final d in [
      {'districtId': 14, 'name': 'Dhaka', 'cityCount': 2},
      {'districtId': 3, 'name': 'Bandarban', 'cityCount': 0},
    ])
      DistrictSummaryModel.fromJson({
        ...d,
        'published': true,
        'displayOrder': 0,
      }),
  ];

  @override
  Future<Result<List<DistrictSummary>>> getPublishedDistricts() async =>
      forbidden
      ? const Err(
          ForbiddenFailure(
            "The customer's roles do not grant the `ManageDirectory` permission.",
          ),
        )
      : Ok(_districts);

  @override
  Future<Result<List<City>>> getPublishedCities(int districtId) async => Ok([
    if (districtId == 14)
      for (final c in [
        {'cityId': 6, 'name': 'Mirpur'},
        {'cityId': 7, 'name': 'Uttara'},
      ])
        CityModel.fromJson({
          ...c,
          'districtId': 14,
          'published': true,
          'displayOrder': 0,
        }),
  ]);

  @override
  Future<Result<Paged<DistrictSummary>>> getDistricts(ListParams params) =>
      throw UnimplementedError();

  @override
  Future<Result<DirectoryImportResult>> importCsv(
    PickedFile file, {
    required bool dryRun,
    ProgressListener? onProgress,
  }) => throw UnimplementedError();

  @override
  Future<Result<ExportedFile>> exportCsv({ProgressListener? onProgress}) =>
      throw UnimplementedError();
}

class _Settings implements AddressSettingsRepository {
  _Settings([this.settings = AddressSettings.defaults]);
  final AddressSettings settings;

  @override
  Future<Result<AddressSettings>> load() async => Ok(settings);

  @override
  Future<Result<AddressSettings>> save(AddressSettings s) async => Ok(s);
}

Future<void> _pump(
  WidgetTester t,
  String location, {
  required _Customers customers,
  _Directory? directory,
  AddressSettings settings = AddressSettings.defaults,
}) async {
  t.view.physicalSize = const Size(900, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        customersRepositoryProvider.overrideWithValue(customers),
        directoryRepositoryProvider.overrideWithValue(
          directory ?? _Directory(),
        ),
        addressSettingsRepositoryProvider.overrideWithValue(
          _Settings(settings),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: location,
          routes: [
            GoRoute(
              path: '/customers/:id',
              builder: (_, _) => const CustomerDetailScreen(customerId: 1),
            ),
            GoRoute(
              path: '/customers/:id/addresses/new',
              builder: (_, _) => const CustomerAddressFormScreen(customerId: 1),
            ),
            GoRoute(
              path: '/customers/:id/addresses/:addressId',
              builder: (_, s) => CustomerAddressFormScreen(
                customerId: 1,
                addressId: int.parse(s.pathParameters['addressId']!),
              ),
            ),
          ],
        ),
      ),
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

Future<void> _pick(WidgetTester t, String dropdown, String option) async {
  await _tap(
    t,
    find.descendant(
      of: find.ancestor(
        of: find.text(dropdown),
        matching: find.byWidgetPredicate((w) => w is AppSelectField),
      ),
      matching: find.byType(InputDecorator),
    ),
  );
  await t.tap(find.text(option).last);
  await t.pumpAndSettle();
}

void main() {
  test('names a customer by full name, else email, else id', () {
    expect(customerDetailFromJson(_customer([])).displayName, 'Jane Doe');
    final noName = {..._customer([]), 'fullName': '  '};
    expect(customerDetailFromJson(noName).displayName, 'jane@example.com');
    final nothing = {...noName, 'email': null};
    expect(customerDetailFromJson(nothing).displayName, 'Customer #1');
  });

  test('parses the new address shape, with nulls', () {
    final c = customerDetailFromJson(_customer([_office, _home]));
    final office = c.addresses.first;
    expect(office.fullName, 'Jane Doe');
    expect(office.addressType, AddressType.office);
    expect(office.isDefaultAddress, isTrue);
    final home = c.addresses.last;
    expect(home.phone, isNull);
    expect(home.streetAddress, isNull);
    expect(home.cityId, isNull);
  });

  testWidgets('lists addresses with type, default badge and place names', (
    t,
  ) async {
    await _pump(t, '/customers/1', customers: _Customers());
    expect(find.text('Addresses (2 of 10)'), findsOneWidget);
    expect(find.text('Office'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(find.text('Mirpur, Dhaka'), findsOneWidget);
    expect(find.text('Bandarban'), findsOneWidget);
  });

  testWidgets('a full address book cannot take another address', (t) async {
    await _pump(
      t,
      '/customers/1',
      customers: _Customers(),
      settings: AddressSettings.defaults.copyWith(addressMaxPerCustomer: 2),
    );
    final add = t.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('Add address'),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    expect(add.onPressed, isNull);
    expect(find.textContaining('The address book is full'), findsOneWidget);
  });

  testWidgets('make default sends the whole address back', (t) async {
    final customers = _Customers();
    await _pump(t, '/customers/1', customers: customers);
    await _tap(t, find.byTooltip('Address actions').last);
    await _tap(t, find.text('Make default'));
    final (id, body) = customers.saved.single;
    expect(id, 3);
    expect(body['isDefaultAddress'], isTrue);
    expect(body['fullName'], 'Jane D');
    expect(body['cityId'], isNull);
    expect(customers.loads, 2);
  });

  testWidgets('delete asks first', (t) async {
    final customers = _Customers();
    await _pump(t, '/customers/1', customers: customers);
    await _tap(t, find.byTooltip('Address actions').last);
    await _tap(t, find.text('Delete'));
    expect(customers.deleted, isEmpty);
    await _tap(t, find.widgetWithText(FilledButton, 'Delete'));
    expect(customers.deleted, [3]);
  });

  testWidgets('adds an address with district and city', (t) async {
    final customers = _Customers();
    await _pump(t, '/customers/1/addresses/new', customers: customers);
    await t.enterText(_field('Full name *'), 'Jane Doe');
    await t.enterText(_field('Phone *'), '+8801700000000');
    await t.enterText(_field('Street address *'), 'House 12, Road 5');
    await _pick(t, 'District *', 'Dhaka');
    await _pick(t, 'City *', 'Uttara');
    await _pick(t, 'Address type *', 'Office');
    await _tap(t, find.text('Save'));

    final (id, body) = customers.saved.single;
    expect(id, isNull);
    expect(body['addressType'], 2);
    expect(body['districtId'], 14);
    expect(body['cityId'], 7);
    expect(body['phone'], '+8801700000000');
  });

  testWidgets('a district without cities hides the city', (t) async {
    final customers = _Customers();
    await _pump(t, '/customers/1/addresses/3', customers: customers);
    expect(find.text('City *'), findsNothing);
    // Phone is required now: the old address must get one before saving.
    await _tap(t, find.text('Save'));
    expect(customers.saved, isEmpty);
    await t.enterText(_field('Phone *'), '01700000000');
    await t.enterText(_field('Street address *'), 'Road 1');
    await _tap(t, find.text('Save'));
    final (id, body) = customers.saved.single;
    expect(id, 3);
    expect(body['districtId'], 3);
    expect(body['cityId'], isNull);
  });

  testWidgets('fields follow the address settings', (t) async {
    await _pump(
      t,
      '/customers/1/addresses/new',
      customers: _Customers(),
      settings: AddressSettings.defaults.copyWith(
        addressEmailEnabled: false,
        addressPhoneRequired: false,
        addressZipRequired: true,
        addressStreetRequired: false,
      ),
    );
    expect(_field('Email'), findsNothing);
    expect(_field('Phone'), findsOneWidget);
    expect(_field('Zip code *'), findsOneWidget);
    expect(_field('Street address'), findsOneWidget);
  });

  testWidgets("a 400 puts each of the server's errors on its field", (t) async {
    final customers = _Customers()
      ..saveResult = const Err(
        ValidationFailure('Validation failed', [
          'phone must be 7 to 15 digits, optionally starting with +',
          'cityId is required',
        ]),
      );
    await _pump(t, '/customers/1/addresses/2', customers: customers);
    await _tap(t, find.text('Save'));
    expect(find.text('Validation failed'), findsOneWidget);
    expect(
      find.text('Phone must be 7 to 15 digits, optionally starting with +'),
      findsOneWidget,
    );
    expect(find.text('CityId is required'), findsOneWidget);
  });

  testWidgets('a 409 (full address book) is shown and the book reloaded', (
    t,
  ) async {
    final customers = _Customers()
      ..saveResult = const Err(ConflictFailure('The address book is full.'));
    await _pump(t, '/customers/1/addresses/2', customers: customers);
    final before = customers.loads;
    await _tap(t, find.text('Save'));
    expect(find.text('The address book is full.'), findsOneWidget);
    expect(customers.loads, greaterThan(before));
  });

  testWidgets('without directory access the form says so and cannot save', (
    t,
  ) async {
    final customers = _Customers();
    await _pump(
      t,
      '/customers/1/addresses/2',
      customers: customers,
      directory: _Directory(forbidden: true),
    );
    expect(find.textContaining('ManageDirectory'), findsOneWidget);
    expect(find.text('District *'), findsNothing);
    await _tap(t, find.text('Save'));
    expect(customers.saved, isEmpty);
  });
}
