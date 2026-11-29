/// Brand palette and the non-Material semantic colours the app needs.
///
/// Material's [ColorScheme] covers the standard roles; [AppPalette] covers
/// the rest (scrims, listing badges, skeletons, shadows, status colours) and
/// is registered as a [ThemeExtension] so it animates with theme changes and
/// is available anywhere via `context.palette`.
library;

import 'package:flutter/material.dart';

/// Seed for the generated Material colour scheme.
const Color kBrandSeed = Color(0xFF5B3FA8);

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.canvas,
    required this.scrimTop,
    required this.scrimBottom,
    required this.badgeRent,
    required this.badgeSale,
    required this.badgeCommercial,
    required this.skeletonBase,
    required this.skeletonHighlight,
    required this.shadow,
    required this.success,
    required this.warning,
    required this.danger,
    required this.star,
    required this.priceHighlight,
    required this.hoverOverlay,
  });

  /// Page background. Slightly off-white in light, near-black in dark.
  final Color canvas;

  /// Gradient laid over listing photos so the price stays readable.
  final Color scrimTop;
  final Color scrimBottom;

  /// Listing-type badges.
  final Color badgeRent;
  final Color badgeSale;
  final Color badgeCommercial;

  /// Skeleton loaders.
  final Color skeletonBase;
  final Color skeletonHighlight;

  /// Soft card shadow.
  final Color shadow;

  /// Status colours, independent of the M3 error role.
  final Color success;
  final Color warning;
  final Color danger;

  /// Rating stars.
  final Color star;

  /// Emphasis behind prices and key figures.
  final Color priceHighlight;

  /// Overlay painted on hover for web/desktop.
  final Color hoverOverlay;

  static const AppPalette light = AppPalette(
    canvas: Color(0xFFF7F6FA),
    scrimTop: Color(0x00000000),
    scrimBottom: Color(0x99000000),
    badgeRent: Color(0xFF3D5AFE),
    badgeSale: Color(0xFF0F7B6C),
    badgeCommercial: Color(0xFF8E5B00),
    skeletonBase: Color(0xFFEDEAF3),
    skeletonHighlight: Color(0xFFF7F5FB),
    shadow: Color(0x14000000),
    success: Color(0xFF0F7B6C),
    warning: Color(0xFFB26A00),
    danger: Color(0xFFC0392B),
    star: Color(0xFFF5A524),
    priceHighlight: Color(0xFFF1ECFF),
    hoverOverlay: Color(0x0A000000),
  );

  static const AppPalette dark = AppPalette(
    canvas: Color(0xFF0E0D12),
    scrimTop: Color(0x00000000),
    scrimBottom: Color(0xCC000000),
    badgeRent: Color(0xFF8FA2FF),
    badgeSale: Color(0xFF5FD3C0),
    badgeCommercial: Color(0xFFF2C078),
    skeletonBase: Color(0xFF232129),
    skeletonHighlight: Color(0xFF2D2A34),
    shadow: Color(0x66000000),
    success: Color(0xFF5FD3C0),
    warning: Color(0xFFF2C078),
    danger: Color(0xFFFF8A7A),
    star: Color(0xFFFFC65C),
    priceHighlight: Color(0xFF241F33),
    hoverOverlay: Color(0x14FFFFFF),
  );

  @override
  AppPalette copyWith({
    Color? canvas,
    Color? scrimTop,
    Color? scrimBottom,
    Color? badgeRent,
    Color? badgeSale,
    Color? badgeCommercial,
    Color? skeletonBase,
    Color? skeletonHighlight,
    Color? shadow,
    Color? success,
    Color? warning,
    Color? danger,
    Color? star,
    Color? priceHighlight,
    Color? hoverOverlay,
  }) {
    return AppPalette(
      canvas: canvas ?? this.canvas,
      scrimTop: scrimTop ?? this.scrimTop,
      scrimBottom: scrimBottom ?? this.scrimBottom,
      badgeRent: badgeRent ?? this.badgeRent,
      badgeSale: badgeSale ?? this.badgeSale,
      badgeCommercial: badgeCommercial ?? this.badgeCommercial,
      skeletonBase: skeletonBase ?? this.skeletonBase,
      skeletonHighlight: skeletonHighlight ?? this.skeletonHighlight,
      shadow: shadow ?? this.shadow,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      star: star ?? this.star,
      priceHighlight: priceHighlight ?? this.priceHighlight,
      hoverOverlay: hoverOverlay ?? this.hoverOverlay,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      scrimTop: Color.lerp(scrimTop, other.scrimTop, t)!,
      scrimBottom: Color.lerp(scrimBottom, other.scrimBottom, t)!,
      badgeRent: Color.lerp(badgeRent, other.badgeRent, t)!,
      badgeSale: Color.lerp(badgeSale, other.badgeSale, t)!,
      badgeCommercial: Color.lerp(badgeCommercial, other.badgeCommercial, t)!,
      skeletonBase: Color.lerp(skeletonBase, other.skeletonBase, t)!,
      skeletonHighlight: Color.lerp(
        skeletonHighlight,
        other.skeletonHighlight,
        t,
      )!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      star: Color.lerp(star, other.star, t)!,
      priceHighlight: Color.lerp(priceHighlight, other.priceHighlight, t)!,
      hoverOverlay: Color.lerp(hoverOverlay, other.hoverOverlay, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  /// The active palette. Falls back to a sensible default if the extension
  /// is missing (for example in a bare `MaterialApp` in a test).
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppPalette.dark
          : AppPalette.light);

  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get texts => Theme.of(this).textTheme;
}
