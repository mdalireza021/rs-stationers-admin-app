import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/mobile_config.dart';
import '../providers/mobile_config_providers.dart';

/// Edits what the storefront app reads on launch. Shown inside the shell,
/// which provides the app bar.
class MobileConfigScreen extends ConsumerWidget {
  const MobileConfigScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(mobileConfigProvider)
      .when(
        loading: () => const SkeletonList(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(mobileConfigProvider),
        ),
        data: (config) => _ConfigForm(config),
      );
}

// The same rules as the server, which has the last word.
final _version = RegExp(r'^\d{1,4}(\.\d{1,4}){0,3}$');
final _countryCode = RegExp(r'^(|\+\d{1,4}|[A-Z]{2})$');

String? _validateVersion(String? v) =>
    _version.hasMatch((v ?? '').trim()) ? null : 'Use a version like 5.0.0';

String? _validateUrl(String? v) {
  final text = (v ?? '').trim();
  if (text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  final ok =
      text.length <= 2000 &&
      !text.contains(' ') &&
      uri != null &&
      uri.scheme == 'https' &&
      uri.host.contains('.');
  return ok ? null : 'Use an https:// address, or leave empty';
}

class _ConfigForm extends ConsumerStatefulWidget {
  const _ConfigForm(this.loaded);
  final MobileConfig loaded;

  @override
  ConsumerState<_ConfigForm> createState() => _ConfigFormState();
}

class _ConfigFormState extends ConsumerState<_ConfigForm> {
  final _key = GlobalKey<FormState>();

  /// What the server holds, to tell which risky switches are being turned on.
  late MobileConfig _saved = widget.loaded;
  late final AppLandingConfig _app = widget.loaded.app;
  late final StoreSwitches? _store = widget.loaded.store;

  late bool _slider = _app.showHomepageSlider;
  late bool _autoPlay = _app.sliderAutoPlay;
  late bool _featured = _app.showFeaturedProducts;
  late bool _bestsellers = _app.showBestsellersOnHomepage;
  late bool _categories = _app.showHomepageCategoryProducts;
  late bool _brands = _app.showManufacturers;
  late bool _androidForce = _app.androidForceUpdate;
  late bool _iosForce = _app.iosForceUpdate;
  late bool _cart = _store?.shoppingCartEnabled ?? true;
  late bool _wishlist = _store?.wishlistEnabled ?? true;
  late bool _closed = _store?.storeClosed ?? false;

  late final _timeout = TextEditingController(
    text: '${_app.sliderAutoPlayTimeout}',
  );
  late final _androidVersion = TextEditingController(text: _app.androidVersion);
  late final _playStore = TextEditingController(text: _app.playStoreUrl);
  late final _iosVersion = TextEditingController(text: _app.iosVersion);
  late final _appStore = TextEditingController(text: _app.appStoreUrl);
  late final _logo = TextEditingController(text: _app.logoUrl);
  late final _country = TextEditingController(text: _app.countryCode);

  bool _saving = false;
  Failure? _failure;

  @override
  void dispose() {
    for (final c in [
      _timeout,
      _androidVersion,
      _playStore,
      _iosVersion,
      _appStore,
      _logo,
      _country,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  MobileConfig _build() => MobileConfig(
    AppLandingConfig(
      showHomepageSlider: _slider,
      sliderAutoPlay: _autoPlay,
      sliderAutoPlayTimeout: int.parse(_timeout.text.trim()),
      showFeaturedProducts: _featured,
      showBestsellersOnHomepage: _bestsellers,
      showHomepageCategoryProducts: _categories,
      showManufacturers: _brands,
      androidVersion: _androidVersion.text.trim(),
      androidForceUpdate: _androidForce,
      playStoreUrl: _playStore.text.trim(),
      iosVersion: _iosVersion.text.trim(),
      iosForceUpdate: _iosForce,
      appStoreUrl: _appStore.text.trim(),
      logoUrl: _logo.text.trim(),
      countryCode: _app.countryCode == null
          ? null
          : _country.text.trim().toUpperCase(),
    ),
    _store == null
        ? null
        : StoreSwitches(
            shoppingCartEnabled: _cart,
            wishlistEnabled: _wishlist,
            storeClosed: _closed,
            returnPolicy: _store.returnPolicy,
          ),
  );

  /// Changes that can lock customers out, in words.
  List<String> _warnings(MobileConfig next) {
    final before = _saved;
    return [
      if (next.app.androidForceUpdate &&
          (!before.app.androidForceUpdate ||
              next.app.androidVersion != before.app.androidVersion))
        'Android apps older than ${next.app.androidVersion} cannot be used until they update.',
      if (next.app.iosForceUpdate &&
          (!before.app.iosForceUpdate ||
              next.app.iosVersion != before.app.iosVersion))
        'iOS apps older than ${next.app.iosVersion} cannot be used until they update.',
      if ((next.store?.storeClosed ?? false) &&
          !(before.store?.storeClosed ?? false))
        'The store closes: nobody can place an order.',
    ];
  }

  /// The server replaces the whole group, so writing it unchanged could undo
  /// what someone else saved since this screen loaded.
  bool _storeChanged(StoreSwitches next) {
    final before = _saved.store!;
    return next.shoppingCartEnabled != before.shoppingCartEnabled ||
        next.wishlistEnabled != before.wishlistEnabled ||
        next.storeClosed != before.storeClosed;
  }

  Future<void> _save() async {
    setState(() => _failure = null);
    if (!_key.currentState!.validate()) {
      _toast('Check the highlighted fields');
      return;
    }
    final next = _build();
    final warnings = _warnings(next);
    if (warnings.isNotEmpty &&
        !await confirmDialog(
          context,
          title: 'Save these changes?',
          message: warnings.join('\n\n'),
          confirm: 'Save',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => _saving = true);
    final store = next.store;
    final r = await ref.read(saveMobileConfigUseCaseProvider)(
      MobileConfig(
        next.app,
        store != null && _storeChanged(store) ? store : null,
      ),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      switch (r) {
        case Ok():
          _saved = next;
          _country.text = next.app.countryCode ?? '';
        case Err(:final failure):
          _failure = failure;
      }
    });
    if (r is Ok) _toast('Configuration saved');
  }

  void _toast(String m) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));

  Widget _section(String title, List<Widget> children) => Card(
    margin: const EdgeInsets.only(bottom: Gap.md),
    child: Padding(
      padding: const EdgeInsets.all(Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Gap.sm,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          ...children,
        ],
      ),
    ),
  );

  Widget _switch(
    String title,
    bool value,
    ValueChanged<bool> onChanged, [
    String? subtitle,
  ]) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle),
    value: value,
    onChanged: _saving ? null : (v) => setState(() => onChanged(v)),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    String? helper,
    TextInputType? keyboard,
    FormFieldValidator<String>? validator,
  }) => TextFormField(
    controller: controller,
    enabled: !_saving,
    keyboardType: keyboard,
    autocorrect: false,
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 2,
      errorMaxLines: 2,
    ),
    validator: validator,
  );

  @override
  Widget build(BuildContext context) {
    // Not a ListView: fields scrolled out of view must still be validated.
    final form = SingleChildScrollView(
      padding: const EdgeInsets.all(Gap.md),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _section('Home page', [
                _switch('Show slider', _slider, (v) => _slider = v),
                _switch('Slider plays by itself', _autoPlay, (v) {
                  _autoPlay = v;
                }),
                _field(
                  'Seconds between slides',
                  _timeout,
                  keyboard: TextInputType.number,
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    return n != null && n >= 1 && n <= 60
                        ? null
                        : 'A whole number from 1 to 60';
                  },
                ),
                _switch('Featured products', _featured, (v) => _featured = v),
                _switch('Bestsellers', _bestsellers, (v) => _bestsellers = v),
                _switch('Category products', _categories, (v) {
                  _categories = v;
                }),
                _switch('Brands', _brands, (v) => _brands = v),
              ]),
              _section('Android app', [
                _field(
                  'Latest Android version',
                  _androidVersion,
                  validator: _validateVersion,
                ),
                _switch(
                  'Force Android update',
                  _androidForce,
                  (v) => _androidForce = v,
                  'Older apps must update before they can be used',
                ),
                _field(
                  'Play Store URL',
                  _playStore,
                  keyboard: TextInputType.url,
                  validator: _validateUrl,
                ),
              ]),
              _section('iOS app', [
                _field(
                  'Latest iOS version',
                  _iosVersion,
                  validator: _validateVersion,
                ),
                _switch(
                  'Force iOS update',
                  _iosForce,
                  (v) => _iosForce = v,
                  'Older apps must update before they can be used',
                ),
                _field(
                  'App Store URL',
                  _appStore,
                  keyboard: TextInputType.url,
                  validator: _validateUrl,
                ),
              ]),
              _section('General', [
                _field(
                  'Logo URL',
                  _logo,
                  helper: "Empty uses the app's built-in logo",
                  keyboard: TextInputType.url,
                  validator: _validateUrl,
                ),
                if (_app.countryCode != null)
                  _field(
                    'Country code',
                    _country,
                    helper: 'A dial code like +880, or two letters like BD',
                    validator: (v) =>
                        _countryCode.hasMatch((v ?? '').trim().toUpperCase())
                        ? null
                        : 'Use +880, BD, or leave empty',
                  ),
              ]),
              if (_store != null)
                _section('Store switches', [
                  _switch('Shopping cart', _cart, (v) => _cart = v),
                  _switch('Wishlist', _wishlist, (v) => _wishlist = v),
                  _switch(
                    'Store closed',
                    _closed,
                    (v) => _closed = v,
                    'Browsing works, ordering does not',
                  ),
                ]),
            ],
          ),
        ),
      ),
    );

    return Form(
      key: _key,
      child: Column(
        children: [
          Expanded(child: form),
          Padding(
            padding: const EdgeInsets.all(Gap.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Next to the button, so a failed save is always in view.
                if (_failure != null) FailureBanner(_failure!),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
