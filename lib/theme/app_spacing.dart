/// Spacing, radius, motion and layout constants.
///
/// Everything in the app should come from here rather than from magic
/// numbers, so the whole UI can be re-tuned in one place.
library;

import 'package:flutter/material.dart';

/// 4pt spacing grid.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Standard horizontal page padding.
  static const EdgeInsets page = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets pageAll = EdgeInsets.all(lg);
  static const EdgeInsets pageVertical = EdgeInsets.symmetric(vertical: lg);

  /// Gap between major sections on a screen.
  static const SizedBox gapSm = SizedBox(height: sm);
  static const SizedBox gapMd = SizedBox(height: md);
  static const SizedBox gapLg = SizedBox(height: lg);
  static const SizedBox gapXl = SizedBox(height: xl);
  static const SizedBox gapXxl = SizedBox(height: xxl);
}

/// Corner radius scale.
abstract final class AppRadius {
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 28;
  static const double pill = 999;

  static const BorderRadius rSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius rMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius rLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius rXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius rXxl = BorderRadius.all(Radius.circular(xxl));
  static const BorderRadius rPill = BorderRadius.all(Radius.circular(pill));

  /// Bottom sheet / drawer shape.
  static const BorderRadius sheet = BorderRadius.vertical(
    top: Radius.circular(xxl),
  );
}

/// Layout breakpoints, shared by the shell and by individual screens.
abstract final class AppBreakpoints {
  /// Below this width: phone layout.
  static const double compact = 600;

  /// At or above this width: rail navigation instead of bottom bar.
  static const double medium = 900;

  /// At or above this width: extended rail, multi-column content.
  static const double expanded = 1200;

  /// Maximum width for readable content on large screens.
  static const double contentMaxWidth = 1200;

  static bool isCompact(double width) => width < compact;
  static bool isMedium(double width) => width >= medium;
  static bool isExpanded(double width) => width >= expanded;
}

/// Motion durations. All animations should respect
/// `MediaQuery.disableAnimations`.
abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
}

/// Elevation is expressed as a soft shadow rather than Material elevation,
/// so cards look modern on both light and dark surfaces.
abstract final class AppElevation {
  static List<BoxShadow> card(Color shadow) => [
    BoxShadow(color: shadow, blurRadius: 16, offset: const Offset(0, 4)),
  ];

  static List<BoxShadow> raised(Color shadow) => [
    BoxShadow(color: shadow, blurRadius: 28, offset: const Offset(0, 10)),
  ];
}
