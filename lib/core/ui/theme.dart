import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

/// Brand seed: every Material role is derived from it.
const brandSeed = Color(0xFF1F5FBF);

/// Status colors Material's scheme does not have.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.info,
    required this.infoContainer,
    required this.onInfoContainer,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  final Color success, onSuccess, successContainer, onSuccessContainer;
  final Color warning, onWarning, warningContainer, onWarningContainer;
  final Color info, infoContainer, onInfoContainer;
  final Color shimmerBase, shimmerHighlight;

  static AppColors forScheme(ColorScheme s) {
    final dark = s.brightness == Brightness.dark;
    return AppColors(
      success: dark ? const Color(0xFF6FD99A) : const Color(0xFF137A3B),
      onSuccess: dark ? const Color(0xFF003919) : Colors.white,
      successContainer: dark
          ? const Color(0xFF0E4D28)
          : const Color(0xFFD9F2E1),
      onSuccessContainer: dark
          ? const Color(0xFFB8F0CB)
          : const Color(0xFF0B5D2A),
      warning: dark ? const Color(0xFFF5C451) : const Color(0xFF8A5D00),
      onWarning: dark ? const Color(0xFF402D00) : Colors.white,
      warningContainer: dark
          ? const Color(0xFF5A4300)
          : const Color(0xFFFFEFC7),
      onWarningContainer: dark
          ? const Color(0xFFFFE08F)
          : const Color(0xFF7A5200),
      info: s.primary,
      infoContainer: s.primaryContainer,
      onInfoContainer: s.onPrimaryContainer,
      shimmerBase: s.surfaceContainerHighest,
      shimmerHighlight: dark ? s.surfaceContainerHigh : s.surfaceContainerLow,
    );
  }

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      success: l(success, other.success),
      onSuccess: l(onSuccess, other.onSuccess),
      successContainer: l(successContainer, other.successContainer),
      onSuccessContainer: l(onSuccessContainer, other.onSuccessContainer),
      warning: l(warning, other.warning),
      onWarning: l(onWarning, other.onWarning),
      warningContainer: l(warningContainer, other.warningContainer),
      onWarningContainer: l(onWarningContainer, other.onWarningContainer),
      info: l(info, other.info),
      infoContainer: l(infoContainer, other.infoContainer),
      onInfoContainer: l(onInfoContainer, other.onInfoContainer),
      shimmerBase: l(shimmerBase, other.shimmerBase),
      shimmerHighlight: l(shimmerHighlight, other.shimmerHighlight),
    );
  }
}

extension AppThemeX on BuildContext {
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ??
      AppColors.forScheme(Theme.of(this).colorScheme);
}

/// Button styles the theme cannot express on its own.
abstract final class AppButtonStyles {
  /// A red filled button for delete and other destructive actions.
  static ButtonStyle danger(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return FilledButton.styleFrom(
      backgroundColor: s.error,
      foregroundColor: s.onError,
    );
  }

  /// A red outlined button, for a destructive action beside a primary one.
  static ButtonStyle dangerOutlined(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return OutlinedButton.styleFrom(
      foregroundColor: s.error,
      side: BorderSide(color: s.error.withValues(alpha: 0.5)),
    );
  }
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final seeded = ColorScheme.fromSeed(
    seedColor: brandSeed,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.tonalSpot,
  );
  // Quieter, more neutral surfaces than the seed gives: admin screens are
  // mostly white space, borders and text, and the brand shows in accents.
  final scheme = seeded.copyWith(
    primary: dark ? const Color(0xFF9EC2FF) : brandSeed,
    onPrimary: dark ? const Color(0xFF00306B) : Colors.white,
    surface: dark ? const Color(0xFF111318) : const Color(0xFFF6F7F9),
    surfaceContainerLowest: dark
        ? const Color(0xFF181B21)
        : const Color(0xFFFFFFFF),
    surfaceContainerLow: dark
        ? const Color(0xFF1C1F26)
        : const Color(0xFFF1F3F6),
    surfaceContainer: dark ? const Color(0xFF21252C) : const Color(0xFFEBEEF2),
    surfaceContainerHigh: dark
        ? const Color(0xFF282C34)
        : const Color(0xFFE4E8ED),
    surfaceContainerHighest: dark
        ? const Color(0xFF30353E)
        : const Color(0xFFDDE2E8),
    onSurface: dark ? const Color(0xFFE4E7EC) : const Color(0xFF111827),
    onSurfaceVariant: dark ? const Color(0xFFA3AAB6) : const Color(0xFF4B5563),
    outline: dark ? const Color(0xFF5A616D) : const Color(0xFF9CA3AF),
    outlineVariant: dark ? const Color(0xFF353A43) : const Color(0xFFDCE0E5),
  );
  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    fontFamily: appFontFamily,
  );
  final text = buildTextTheme(base.textTheme, scheme);
  final smallShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Radii.sm),
  );
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(Radii.sm),
    borderSide: BorderSide(color: c, width: w),
  );
  const buttonSize = Size(64, ControlSize.touch);
  const buttonPadding = EdgeInsets.symmetric(horizontal: 20);

  return base.copyWith(
    textTheme: text,
    extensions: [AppColors.forScheme(scheme)],
    scaffoldBackgroundColor: scheme.surface,
    canvasColor: scheme.surface,
    // Phones and tablets are touched: full-size targets everywhere.
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surfaceContainerLowest,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: Gap.md,
      toolbarHeight: 56,
      titleTextStyle: text.titleMedium?.copyWith(fontSize: 17),
      shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      // Labels sit above the box (see FieldShell), never inside it.
      floatingLabelBehavior: FloatingLabelBehavior.never,
      isDense: false,
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
      constraints: const BoxConstraints(minHeight: ControlSize.touch),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: FieldTokens.padH,
        vertical: 13,
      ),
      border: border(scheme.outline),
      enabledBorder: border(scheme.outlineVariant.withValues(alpha: 1)),
      focusedBorder: border(scheme.primary, 1.6),
      errorBorder: border(scheme.error),
      focusedErrorBorder: border(scheme.error, 1.6),
      disabledBorder: border(scheme.outlineVariant.withValues(alpha: 0.6)),
      hintStyle: text.bodyLarge?.copyWith(
        color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
      ),
      helperStyle: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      errorStyle: text.bodySmall?.copyWith(
        color: scheme.error,
        fontWeight: FontWeight.w500,
      ),
      helperMaxLines: 4,
      errorMaxLines: 4,
      prefixIconColor: scheme.onSurfaceVariant,
      suffixIconColor: scheme.onSurfaceVariant,
      prefixStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
      suffixStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
      prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      counterStyle: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
      labelStyle: text.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: scheme.primary,
      selectionColor: scheme.primary.withValues(alpha: 0.25),
      selectionHandleColor: scheme.primary,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        padding: buttonPadding,
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
        shape: smallShape,
        elevation: 0,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: buttonSize,
        padding: buttonPadding,
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
        shape: smallShape,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        padding: buttonPadding,
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
        foregroundColor: scheme.onSurface,
        backgroundColor: scheme.surfaceContainerLowest,
        side: BorderSide(color: scheme.outlineVariant),
        shape: smallShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, ControlSize.touch),
        padding: const EdgeInsets.symmetric(horizontal: Gap.md),
        textStyle: text.labelLarge?.copyWith(fontSize: 15),
        shape: smallShape,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(ControlSize.touch, ControlSize.touch),
        shape: smallShape,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 2,
      highlightElevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
      ),
      extendedTextStyle: text.labelLarge?.copyWith(fontSize: 15),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(48, ControlSize.touch - 4),
        textStyle: text.labelLarge,
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surfaceContainerLowest,
        foregroundColor: scheme.onSurfaceVariant,
        selectedBackgroundColor: scheme.secondaryContainer,
        selectedForegroundColor: scheme.onSecondaryContainer,
        shape: smallShape,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.xs),
      ),
      side: BorderSide(color: scheme.outline, width: 1.5),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? scheme.primary : scheme.outline,
      ),
    ),
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? Colors.transparent
            : scheme.outline,
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      side: BorderSide(color: scheme.outlineVariant),
      backgroundColor: scheme.surfaceContainerLowest,
      selectedColor: scheme.secondaryContainer,
      labelStyle: text.labelLarge?.copyWith(color: scheme.onSurface),
      secondaryLabelStyle: text.labelLarge?.copyWith(
        color: scheme.onSecondaryContainer,
      ),
      padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: 6),
      showCheckmark: false,
    ),
    listTileTheme: ListTileThemeData(
      shape: smallShape,
      minTileHeight: 56,
      contentPadding: const EdgeInsets.symmetric(horizontal: Gap.md),
      titleTextStyle: text.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
      subtitleTextStyle: text.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
      iconColor: scheme.onSurfaceVariant,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      showCloseIcon: true,
      insetPadding: const EdgeInsets.all(Gap.md),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      contentTextStyle: text.bodyMedium?.copyWith(
        color: scheme.onInverseSurface,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: Gap.md,
        vertical: Gap.lg,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
      ),
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: scheme.surfaceContainerLowest,
      showDragHandle: true,
      dragHandleColor: scheme.outline,
      dragHandleSize: const Size(36, 4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      textStyle: text.bodyLarge,
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerLowest),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(4),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.md),
            side: BorderSide(color: scheme.outlineVariant),
          ),
        ),
      ),
    ),
    searchBarTheme: SearchBarThemeData(
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerLowest),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      constraints: const BoxConstraints(minHeight: ControlSize.touch),
      side: WidgetStatePropertyAll(BorderSide(color: scheme.outlineVariant)),
      shape: WidgetStatePropertyAll(smallShape),
      textStyle: WidgetStatePropertyAll(text.bodyLarge),
      hintStyle: WidgetStatePropertyAll(
        text.bodyLarge?.copyWith(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.65),
        ),
      ),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
      ),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 400),
      textStyle: text.labelSmall?.copyWith(color: scheme.onInverseSurface),
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(Radii.sm),
      ),
    ),
    badgeTheme: BadgeThemeData(
      backgroundColor: scheme.primary,
      textColor: scheme.onPrimary,
      textStyle: text.labelSmall,
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      width: 300,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.secondaryContainer,
      labelTextStyle: WidgetStatePropertyAll(text.labelSmall),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      indicatorColor: scheme.secondaryContainer,
      selectedLabelTextStyle: text.labelSmall,
      unselectedLabelTextStyle: text.labelSmall,
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle: text.labelLarge,
      unselectedLabelStyle: text.labelLarge,
      labelColor: scheme.primary,
      unselectedLabelColor: scheme.onSurfaceVariant,
      indicatorColor: scheme.primary,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: scheme.outlineVariant,
      tabAlignment: TabAlignment.start,
    ),
    expansionTileTheme: ExpansionTileThemeData(
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: scheme.onSurfaceVariant,
      collapsedIconColor: scheme.onSurfaceVariant,
    ),
    dataTableTheme: DataTableThemeData(
      headingTextStyle: text.labelMedium?.copyWith(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
      dataTextStyle: text.bodyMedium?.copyWith(fontFeatures: tabularFigures),
      headingRowColor: WidgetStatePropertyAll(scheme.surfaceContainerLow),
      dataRowMinHeight: 48,
      dataRowMaxHeight: 56,
      headingRowHeight: 44,
      dividerThickness: 1,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      linearTrackColor: scheme.surfaceContainerHighest,
    ),
  );
}
