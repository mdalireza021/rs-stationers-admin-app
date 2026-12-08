import 'package:material_ui/material_ui.dart';

/// Spacing, radius and breakpoint tokens.
class Gap {
  static const xs = 4.0, sm = 8.0, md = 16.0, lg = 24.0, xl = 32.0;
}

class Radii {
  static const sm = 8.0, md = 12.0, lg = 16.0, pill = 999.0;
}

class Breakpoints {
  static const wide = 900.0;
  static bool isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= wide;
}

/// Animation timings shared by transitions, shimmer and feedback.
class Motion {
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
  static const shimmer = Duration(milliseconds: 1400);
  static const curve = Curves.easeOutCubic;
}

class Elevations {
  static const none = 0.0, low = 1.0, mid = 3.0, high = 6.0;
}

class IconSizes {
  static const sm = 16.0, md = 20.0, lg = 24.0, xl = 48.0;
}

/// Content widths that keep lines readable on tablets.
class ContentWidth {
  static const form = 880.0, list = 1200.0, detail = 720.0;
}
