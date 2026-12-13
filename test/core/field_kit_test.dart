import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rs_sta_admin_app/core/ui/forms/forms.dart';
import 'package:rs_sta_admin_app/core/ui/theme.dart';

const _phone = Size(390, 844);
const _tablet = Size(1024, 1366);

Future<void> _pump(WidgetTester t, Widget child, {Size size = _phone}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    ),
  );
}

enum _Fruit { apple, pear }

class _SelectProbe extends StatefulWidget {
  const _SelectProbe({required this.formKey});
  final GlobalKey<FormState> formKey;
  @override
  State<_SelectProbe> createState() => _SelectProbeState();
}

class _SelectProbeState extends State<_SelectProbe> {
  _Fruit? fruit;
  @override
  Widget build(BuildContext context) => Form(
    key: widget.formKey,
    child: AppSelectField<_Fruit>(
      label: 'Fruit',
      required: true,
      value: fruit,
      options: const [
        SelectOption(_Fruit.apple, 'Apple'),
        SelectOption(_Fruit.pear, 'Pear'),
      ],
      onChanged: (v) => setState(() => fruit = v),
    ),
  );
}

void main() {
  group('AppTextField', () {
    testWidgets('label sits above the box with a red asterisk', (t) async {
      final c = TextEditingController();
      await _pump(
        t,
        AppTextField(controller: c, label: 'Name', required: true),
      );
      expect(find.text('Name *'), findsOneWidget);
      final label = t.getRect(find.text('Name *'));
      final box = t.getRect(find.byType(TextFormField));
      expect(label.bottom, lessThanOrEqualTo(box.top + 1));
    });

    testWidgets('required blocks an empty value with an error', (t) async {
      final key = GlobalKey<FormState>();
      await _pump(
        t,
        Form(
          key: key,
          child: AppTextField(
            controller: TextEditingController(),
            label: 'Name',
            required: true,
          ),
        ),
      );
      expect(key.currentState!.validate(), isFalse);
      await t.pump();
      expect(find.text('Required'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    });

    testWidgets('a password can be shown and hidden', (t) async {
      await _pump(
        t,
        AppTextField(
          controller: TextEditingController(text: 'secret'),
          label: 'Password',
          obscureText: true,
        ),
      );
      EditableText field() => t.widget(find.byType(EditableText));
      expect(field().obscureText, isTrue);
      await t.tap(find.byTooltip('Show password'));
      await t.pump();
      expect(field().obscureText, isFalse);
      await t.tap(find.byTooltip('Hide password'));
      await t.pump();
      expect(field().obscureText, isTrue);
    });

    testWidgets('inputs are a full touch target on a phone', (t) async {
      await _pump(
        t,
        AppTextField(controller: TextEditingController(), label: 'Name'),
      );
      expect(t.getSize(find.byType(TextFormField)).height, greaterThan(47));
    });
  });

  group('AppSelectField', () {
    testWidgets('on a phone the choices open in a bottom sheet', (t) async {
      final key = GlobalKey<FormState>();
      await _pump(t, _SelectProbe(formKey: key));
      expect(key.currentState!.validate(), isFalse);
      await t.pump();
      expect(find.text('Required'), findsOneWidget);

      await t.tap(find.byType(InputDecorator));
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      await t.tap(find.text('Pear'));
      await t.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('Pear'), findsOneWidget);
      expect(key.currentState!.validate(), isTrue);
    });

    testWidgets('on a tablet the choices open in a menu', (t) async {
      await _pump(t, _SelectProbe(formKey: GlobalKey()), size: _tablet);
      await t.tap(find.byType(InputDecorator));
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(
        find.byType(PopupMenuItem<SelectOption<_Fruit>>),
        findsNWidgets(2),
      );
      await t.tap(find.text('Apple').last);
      await t.pumpAndSettle();
      expect(find.text('Apple'), findsOneWidget);
    });
  });

  testWidgets('AppSearchField clears with one tap', (t) async {
    final c = TextEditingController();
    String? last;
    await _pump(t, AppSearchField(controller: c, onChanged: (v) => last = v));
    expect(find.byTooltip('Clear search'), findsNothing);
    await t.enterText(find.byType(TextField), 'pens');
    await t.pump();
    await t.tap(find.byTooltip('Clear search'));
    await t.pump();
    expect(c.text, isEmpty);
    expect(last, '');
  });

  group('showAppDialog', () {
    Future<void> open(WidgetTester t, Size size) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Builder(
            builder: (c) => Scaffold(
              body: TextButton(
                onPressed: () => showAppDialog<void>(
                  context: c,
                  builder: (_) => const AppDialog(
                    title: 'Add note',
                    content: Text('Body'),
                    actions: [Text('Save')],
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
    }

    testWidgets('is a bottom sheet on a phone', (t) async {
      await open(t, _phone);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Add note'), findsOneWidget);
    });

    testWidgets('is a dialog on a tablet', (t) async {
      await open(t, _tablet);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
    });
  });
}
