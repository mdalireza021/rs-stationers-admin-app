import 'package:flutter/material.dart';

/// Spacing, radius and breakpoint tokens.
class Gap {
  static const xs = 4.0, sm = 8.0, md = 16.0, lg = 24.0, xl = 32.0;
}

class Radii {
  static const sm = 8.0, md = 12.0, lg = 16.0;
}

class Breakpoints {
  static const wide = 900.0;
  static bool isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= wide;
}
