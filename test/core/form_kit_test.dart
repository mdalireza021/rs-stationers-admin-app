import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';

void main() {
  group('fieldErrorsFrom', () {
    test('assigns each server message to the field it names', () {
      final e = fieldErrorsFrom(
        const ValidationFailure('Validation failed', [
          'name should not be empty',
          'seName is already used',
          'logoUrl must be an https URL',
          'something unrelated',
        ]),
        const ['name', 'seName', 'logoUrl'],
      );
      expect(e, {
        'name': 'Name should not be empty',
        'seName': 'SeName is already used',
        'logoUrl': 'LogoUrl must be an https URL',
      });
    });

    test('does not match a field that is only a prefix of a word', () {
      final e = fieldErrorsFrom(
        const ValidationFailure('Bad', ['names must be unique']),
        const ['name'],
      );
      expect(e, isEmpty);
    });

    test('ignores failures other than validation', () {
      expect(
        fieldErrorsFrom(const ConflictFailure('name taken'), const ['name']),
        isEmpty,
      );
    });
  });

  group('Validators', () {
    test('wholeNumber', () {
      final v = Validators.wholeNumber(min: 1, max: 60);
      expect(v(''), isNull);
      expect(v('5'), isNull);
      expect(v('x'), 'Whole number');
      expect(v('0'), 'Not below 1');
      expect(v('61'), 'Not above 60');
    });

    test('decimal, url, email and compose', () {
      expect(Validators.decimal(min: 0)('-1'), 'Not below 0');
      expect(Validators.decimal()('abc'), 'Enter a number');
      final money = Validators.decimal(min: 0, max: 100, maxDecimals: 2);
      expect(money('99.99'), isNull);
      expect(money('100.5'), 'Not above 100');
      expect(money('1.234'), 'At most 2 decimal places');
      expect(Validators.url(httpsOnly: true)('http://a.com'), isNotNull);
      expect(Validators.url()('https://a.com/x'), isNull);
      expect(Validators.email()('a@b.co'), isNull);
      expect(Validators.email()('nope'), isNotNull);
      final both = Validators.compose([
        Validators.required,
        Validators.email(),
      ]);
      expect(both(''), 'Required');
      expect(both('x'), 'Enter a valid email');
    });
  });

  group('FormSubmitMixin with AppFormScaffold', () {
    testWidgets('server errors show under their field and clear on edit', (
      t,
    ) async {
      await _pump(
        t,
        _Probe(
          result: const Err(
            ValidationFailure('Validation failed', ['name is taken']),
          ),
        ),
      );
      await t.enterText(find.byType(TextFormField), 'Pens');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Validation failed'), findsOneWidget); // banner
      expect(find.text('Name is taken'), findsOneWidget); // under the field

      await t.enterText(find.byType(TextFormField), 'Pencils');
      await t.pump();
      expect(find.text('Name is taken'), findsNothing);
    });

    testWidgets('a required field blocks the call', (t) async {
      final probe = _Probe(result: const Ok(1));
      await _pump(t, probe);
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(find.text('Required'), findsOneWidget);
      expect(probe.calls, 0);
    });

    testWidgets('success leaves with a toast', (t) async {
      final probe = _Probe(result: const Ok(1));
      await _pump(t, probe);
      await t.enterText(find.byType(TextFormField), 'Pens');
      await t.tap(find.text('Save'));
      await t.pumpAndSettle();
      expect(probe.calls, 1);
      expect(find.text('List'), findsOneWidget);
      expect(find.text('Saved'), findsOneWidget);
    });

    testWidgets('back with unsaved edits asks first', (t) async {
      await _pump(t, _Probe(result: const Ok(1)));
      await t.enterText(find.byType(TextFormField), 'Draft');
      await t.pump();
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);

      await t.tap(find.text('Keep editing'));
      await t.pumpAndSettle();
      expect(find.text('Probe'), findsOneWidget);

      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      await t.tap(find.text('Discard'));
      await t.pumpAndSettle();
      expect(find.text('List'), findsOneWidget);
    });

    testWidgets('back with no edits leaves at once', (t) async {
      await _pump(t, _Probe(result: const Ok(1)));
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('List'), findsOneWidget);
    });
  });
}

Future<void> _pump(WidgetTester t, _Probe probe) async {
  await t.pumpWidget(
    MaterialApp.router(
      routerConfig: GoRouter(
        initialLocation: '/form',
        routes: [
          GoRoute(path: '/form', builder: (_, _) => probe),
          GoRoute(
            path: '/list',
            builder: (_, _) => const Scaffold(body: Text('List')),
          ),
        ],
      ),
    ),
  );
  await t.pumpAndSettle();
}

// ignore: must_be_immutable
class _Probe extends StatefulWidget {
  _Probe({required this.result});
  final Result<int> result;
  int calls = 0;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> with FormSubmitMixin<_Probe> {
  final _name = TextEditingController();

  @override
  String get fallbackLocation => '/list';

  @override
  Iterable<String> get serverFieldKeys => const ['name'];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppFormScaffold(
    title: 'Probe',
    formKey: formKey,
    saving: saving,
    dirty: dirty,
    failure: failure,
    onChanged: markDirty,
    onLeave: leave,
    onSave: () => submit(() async {
      widget.calls++;
      return widget.result;
    }, successMessage: 'Saved'),
    children: [
      FormSection(
        children: [
          AppTextField(
            controller: _name,
            label: 'Name',
            required: true,
            serverError: fieldError('name'),
            onChanged: (_) => clearFieldError('name'),
          ),
        ],
      ),
    ],
  );
}
