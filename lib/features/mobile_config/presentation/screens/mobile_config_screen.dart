import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/forms/unsaved_changes.dart';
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
        loading: () => const FormSkeleton(),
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
const _returnPolicyMax = 200;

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

class _ConfigFormState extends ConsumerState<_ConfigForm>
    with FormSubmitMixin<_ConfigForm> {
  @override
  String get fallbackLocation => '/mobile-config';

  @override
  Iterable<String> get serverFieldKeys => const [
    'sliderAutoPlayTimeout',
    'androidVersion',
    'playStoreUrl',
    'iosVersion',
    'appStoreUrl',
    'logoUrl',
    'countryCode',
    'returnPolicy',
  ];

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
  late bool _avatars = _app.allowCustomersToUploadAvatars;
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
  late final _returnPolicy = TextEditingController(text: _store?.returnPolicy);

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
      _returnPolicy,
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
      allowCustomersToUploadAvatars: _avatars,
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
            returnPolicy: _returnPolicyText,
          ),
  );

  /// Trimmed like the server does; empty is null, which hides the policy.
  String? get _returnPolicyText {
    final t = _returnPolicy.text.trim();
    return t.isEmpty ? null : t;
  }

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
        next.storeClosed != before.storeClosed ||
        next.returnPolicy != before.returnPolicy;
  }

  Future<void> _save() async {
    if (saving || !await validateAndReveal() || !mounted) return;
    final next = _build();
    final warnings = _warnings(next);
    if (warnings.isNotEmpty &&
        !await confirmDialog(
          context,
          title: 'Save these changes?',
          message: warnings.join('\n\n'),
          confirm: 'Save',
          icon: Icons.warning_amber_rounded,
        )) {
      return;
    }
    if (!mounted) return;
    final store = next.store;
    await submit(
      () => ref.read(saveMobileConfigUseCaseProvider)(
        MobileConfig(
          next.app,
          store != null && _storeChanged(store) ? store : null,
        ),
      ),
      leaveOnSuccess: false,
      successMessage: 'Configuration saved',
      onSuccess: (_) => setState(() {
        _saved = next;
        _country.text = next.app.countryCode ?? '';
        if (next.store != null) {
          _returnPolicy.text = next.store!.returnPolicy ?? '';
        }
      }),
    );
  }

  Widget _switch(
    String title,
    bool value,
    ValueChanged<bool> onChanged, [
    String? subtitle,
  ]) => SwitchField(
    label: title,
    description: subtitle,
    value: value,
    onChanged: saving
        ? null
        : (v) {
            setState(() => onChanged(v));
            markDirty();
          },
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    required String key,
    String? helper,
    TextInputType? keyboard,
    FieldValidator? validator,
  }) => AppTextField(
    controller: controller,
    label: label,
    enabled: !saving,
    keyboardType: keyboard,
    autocorrect: false,
    helper: helper,
    validator: validator,
    serverError: fieldError(key),
    onChanged: (_) => clearFieldError(key),
  );

  @override
  Widget build(BuildContext context) {
    // Not a ListView: fields scrolled out of view must still be validated.
    final form = SingleChildScrollView(
      padding: const EdgeInsets.all(Gap.md),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.form),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FormSection(
                title: 'Home page',
                children: [
                  _switch('Show slider', _slider, (v) => _slider = v),
                  _switch('Slider plays by itself', _autoPlay, (v) {
                    _autoPlay = v;
                  }),
                  _field(
                    'Seconds between slides',
                    _timeout,
                    key: 'sliderAutoPlayTimeout',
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
                ],
              ),
              FormSection(
                title: 'Customer accounts',
                children: [
                  _switch(
                    'Customers can upload avatars',
                    _avatars,
                    (v) => _avatars = v,
                    'Off hides upload and change. Customers can still remove '
                        'their avatar',
                  ),
                ],
              ),
              FormSection(
                title: 'Android app',
                children: [
                  _field(
                    'Latest Android version',
                    _androidVersion,
                    key: 'androidVersion',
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
                    key: 'playStoreUrl',
                    keyboard: TextInputType.url,
                    validator: _validateUrl,
                  ),
                ],
              ),
              FormSection(
                title: 'iOS app',
                children: [
                  _field(
                    'Latest iOS version',
                    _iosVersion,
                    key: 'iosVersion',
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
                    key: 'appStoreUrl',
                    keyboard: TextInputType.url,
                    validator: _validateUrl,
                  ),
                ],
              ),
              FormSection(
                title: 'General',
                children: [
                  _field(
                    'Logo URL',
                    _logo,
                    key: 'logoUrl',
                    helper: "Empty uses the app's built-in logo",
                    keyboard: TextInputType.url,
                    validator: _validateUrl,
                  ),
                  if (_app.countryCode != null)
                    _field(
                      'Country code',
                      _country,
                      key: 'countryCode',
                      helper: 'A dial code like +880, or two letters like BD',
                      validator: (v) =>
                          _countryCode.hasMatch((v ?? '').trim().toUpperCase())
                          ? null
                          : 'Use +880, BD, or leave empty',
                    ),
                ],
              ),
              if (_store != null)
                FormSection(
                  title: 'Store switches',
                  children: [
                    _switch('Shopping cart', _cart, (v) => _cart = v),
                    _switch('Wishlist', _wishlist, (v) => _wishlist = v),
                    _switch(
                      'Store closed',
                      _closed,
                      (v) => _closed = v,
                      'Browsing works, ordering does not',
                    ),
                    AppTextField(
                      controller: _returnPolicy,
                      label: 'Return policy',
                      enabled: !saving,
                      maxLength: _returnPolicyMax,
                      helper: 'Shown on every product page. Empty hides it',
                      validator: (v) =>
                          (v ?? '').trim().length <= _returnPolicyMax
                          ? null
                          : 'At most $_returnPolicyMax characters',
                      serverError: fieldError('returnPolicy'),
                      onChanged: (_) => clearFieldError('returnPolicy'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );

    final unsaved = ref.watch(unsavedChangesProvider.notifier);
    if (ref.read(unsavedChangesProvider) != dirty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unsaved.state = dirty;
      });
    }
    final content = Form(
      key: formKey,
      onChanged: markDirty,
      child: Column(
        children: [
          Expanded(child: form),
          Padding(
            padding: const EdgeInsets.all(Gap.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Next to the button, so a failed save is always in view.
                if (failure != null) FailureBanner(failure!),
                SubmitButton(
                  label: 'Save',
                  busy: saving,
                  onPressed: _save,
                  expand: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return UnsavedChangesGuard(
      dirty: dirty,
      onLeave: () => context.go('/'),
      child: content,
    );
  }
}
