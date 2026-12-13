import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'tokens.dart';

/// Paints a moving highlight across every [ShimmerBox] below it.
///
/// One animation drives the whole subtree, so the sweep lines up across
/// rows. Honors the platform's reduce-motion setting.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Motion.shimmer,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Semantics(
      label: 'Loading',
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _c,
          child: widget.child,
          builder: (context, child) => ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              final dx = (bounds.width * 3) * _c.value - bounds.width;
              return LinearGradient(
                colors: [
                  colors.shimmerBase,
                  colors.shimmerHighlight,
                  colors.shimmerBase,
                ],
                stops: const [0.35, 0.5, 0.65],
                transform: _Slide(dx),
              ).createShader(Rect.fromLTWH(0, 0, bounds.width, bounds.height));
            },
            child: child,
          ),
        ),
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.dx);
  final double dx;
  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(dx, 0, 0);
}

/// A placeholder block; put it inside a [Shimmer].
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = Radii.sm,
  });
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: context.appColors.shimmerBase,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// A line of placeholder text, [widthFactor] of the available width.
class ShimmerLine extends StatelessWidget {
  const ShimmerLine({super.key, this.widthFactor = 1, this.height = 12});
  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    alignment: AlignmentDirectional.centerStart,
    widthFactor: widthFactor,
    child: ShimmerBox(height: height, radius: Radii.sm / 2),
  );
}

class ShimmerCircle extends StatelessWidget {
  const ShimmerCircle({super.key, this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) =>
      ShimmerBox(width: size, height: size, radius: size / 2);
}

/// Card rows shaped like [ListCard], shown while a list loads.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({
    super.key,
    this.count = 8,
    this.leading = false,
    this.shrinkWrap = false,
    this.padding = Gap.md,
  });
  final int count;
  final bool leading;

  /// For use inside another scrollable (a list footer).
  final bool shrinkWrap;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final border = Theme.of(context).colorScheme.outlineVariant;
    return Shimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: shrinkWrap,
        padding: EdgeInsets.all(padding),
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
        itemBuilder: (_, i) => Container(
          padding: const EdgeInsets.all(Gap.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.md),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              if (leading) ...[
                const ShimmerCircle(),
                const SizedBox(width: Gap.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerLine(widthFactor: i.isEven ? 0.6 : 0.45, height: 14),
                    const SizedBox(height: Gap.sm),
                    ShimmerLine(widthFactor: i.isEven ? 0.35 : 0.5),
                  ],
                ),
              ),
              const SizedBox(width: Gap.md),
              const ShimmerBox(width: 64, height: 20, radius: Radii.pill),
            ],
          ),
        ),
      ),
    );
  }
}

/// Header plus rows, shaped like [AppDataTable].
class TableSkeleton extends StatelessWidget {
  const TableSkeleton({super.key, this.rows = 10, this.columns = 5});
  final int rows;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget row(double h) => Container(
      height: h,
      padding: const EdgeInsets.symmetric(horizontal: Gap.md),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        children: [
          for (var c = 0; c < columns; c++) ...[
            if (c > 0) const SizedBox(width: Gap.lg),
            Expanded(
              flex: c == 0 ? 3 : 2,
              child: ShimmerLine(widthFactor: c.isEven ? 0.7 : 0.5),
            ),
          ],
        ],
      ),
    );
    return Shimmer(
      child: Column(
        children: [row(44), for (var i = 0; i < rows; i++) row(52)],
      ),
    );
  }
}

/// Labelled fields in sections, shown while a form's record loads.
class FormSkeleton extends StatelessWidget {
  const FormSkeleton({super.key, this.fields = 6});
  final int fields;

  @override
  Widget build(BuildContext context) => Shimmer(
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(Gap.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ShimmerLine(widthFactor: 0.3, height: 16),
          const SizedBox(height: Gap.md),
          for (var i = 0; i < fields; i++) ...[
            const ShimmerBox(height: 52),
            const SizedBox(height: Gap.md),
          ],
          const SizedBox(height: Gap.sm),
          const Align(
            alignment: AlignmentDirectional.centerEnd,
            child: ShimmerBox(width: 120, height: 48),
          ),
        ],
      ),
    ),
  );
}

/// Label/value rows in a card, shown while a detail screen loads.
class DetailSkeleton extends StatelessWidget {
  const DetailSkeleton({super.key, this.rows = 6});
  final int rows;

  @override
  Widget build(BuildContext context) => Shimmer(
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(Gap.md),
      children: [
        const ShimmerLine(widthFactor: 0.5, height: 22),
        const SizedBox(height: Gap.sm),
        const ShimmerLine(widthFactor: 0.3),
        const SizedBox(height: Gap.lg),
        for (var i = 0; i < rows; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Gap.sm + 2),
            child: Row(
              children: [
                const Expanded(child: ShimmerLine(widthFactor: 0.5)),
                Expanded(child: ShimmerLine(widthFactor: i.isEven ? 0.8 : 0.6)),
              ],
            ),
          ),
      ],
    ),
  );
}

/// A grid of KPI card placeholders for the dashboard.
class KpiSkeleton extends StatelessWidget {
  const KpiSkeleton({super.key, this.count = 6});
  final int count;

  @override
  Widget build(BuildContext context) {
    final border = Theme.of(context).colorScheme.outlineVariant;
    return Shimmer(
      child: LayoutBuilder(
        builder: (context, c) {
          final cols = c.maxWidth >= Breakpoints.wide ? 3 : 2;
          return GridView.count(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(Gap.md),
            crossAxisCount: cols,
            mainAxisSpacing: Gap.md,
            crossAxisSpacing: Gap.md,
            childAspectRatio: 1.7,
            children: [
              for (var i = 0; i < count; i++)
                Container(
                  padding: const EdgeInsets.all(Gap.md),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Radii.md),
                    border: Border.all(color: border),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerLine(widthFactor: 0.5),
                      Spacer(),
                      ShimmerLine(widthFactor: 0.7, height: 24),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
