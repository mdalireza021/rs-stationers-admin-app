import 'package:material_ui/material_ui.dart';

/// The app's type family. The font files live in `assets/fonts/` (see README);
/// when they are missing Flutter falls back to the platform font.
const appFontFamily = 'Inter';

/// Figures of equal width so numbers line up in tables and totals.
const tabularFigures = [FontFeature.tabularFigures()];

/// A type scale tuned for dense admin screens.
TextTheme buildTextTheme(TextTheme base, ColorScheme scheme) {
  TextStyle? s(
    TextStyle? style, {
    required double size,
    required FontWeight weight,
    double height = 1.35,
    double spacing = 0,
  }) => style?.copyWith(
    fontFamily: appFontFamily,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
  );

  return base
      .copyWith(
        displaySmall: s(
          base.displaySmall,
          size: 32,
          weight: FontWeight.w700,
          height: 1.2,
          spacing: -0.5,
        ),
        headlineMedium: s(
          base.headlineMedium,
          size: 26,
          weight: FontWeight.w700,
          height: 1.25,
          spacing: -0.4,
        ),
        headlineSmall: s(
          base.headlineSmall,
          size: 22,
          weight: FontWeight.w700,
          height: 1.25,
          spacing: -0.3,
        ),
        titleLarge: s(
          base.titleLarge,
          size: 19,
          weight: FontWeight.w600,
          height: 1.3,
          spacing: -0.2,
        ),
        titleMedium: s(base.titleMedium, size: 16, weight: FontWeight.w600),
        titleSmall: s(base.titleSmall, size: 14, weight: FontWeight.w600),
        bodyLarge: s(base.bodyLarge, size: 15, weight: FontWeight.w400),
        bodyMedium: s(base.bodyMedium, size: 14, weight: FontWeight.w400),
        bodySmall: s(base.bodySmall, size: 12.5, weight: FontWeight.w400),
        labelLarge: s(
          base.labelLarge,
          size: 14,
          weight: FontWeight.w600,
          spacing: 0.1,
        ),
        labelMedium: s(
          base.labelMedium,
          size: 12.5,
          weight: FontWeight.w500,
          spacing: 0.2,
        ),
        labelSmall: s(
          base.labelSmall,
          size: 11.5,
          weight: FontWeight.w500,
          spacing: 0.3,
        ),
      )
      .apply(
        fontFamily: appFontFamily,
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      );
}

extension NumericText on TextStyle {
  /// The same style with tabular figures, for numbers and money.
  TextStyle get tabular => copyWith(fontFeatures: tabularFigures);
}
