import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Round avatar showing a profile photo or the person's initials.
///
/// Falls back to a deterministic tint derived from the name, so the same
/// person keeps the same colour everywhere in the app.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    this.name,
    this.imageUrl,
    this.imageProvider,
    this.radius = 20,
    this.icon,
  });

  final String? name;
  final String? imageUrl;

  /// Takes precedence over [imageUrl]; lets callers keep a cached provider.
  final ImageProvider? imageProvider;
  final double radius;
  final IconData? icon;

  String get _initials {
    final trimmed = (name ?? '').trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Color _background(BuildContext context) {
    final scheme = context.colors;
    final seed = (name ?? '').codeUnits.fold<int>(0, (a, b) => a + b);
    return HSLColor.fromColor(scheme.primary)
        .withHue((seed * 37) % 360)
        .withSaturation(0.45)
        .withLightness(scheme.brightness == Brightness.dark ? 0.30 : 0.90)
        .toColor();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.texts;
    final provider =
        imageProvider ??
        (imageUrl != null && imageUrl!.isNotEmpty
            ? NetworkImage(imageUrl!)
            : null);
    final hasImage = provider != null;
    final background = hasImage
        ? scheme.surfaceContainerHigh
        : _background(context);
    final foreground = scheme.brightness == Brightness.dark
        ? Colors.white
        : Colors.black.withValues(alpha: 0.72);

    return Semantics(
      label: name != null && name!.isNotEmpty ? 'Avatar for $name' : 'Avatar',
      child: CircleAvatar(
        radius: radius,
        backgroundColor: background,
        backgroundImage: provider,
        child: hasImage
            ? null
            : (icon != null
                  ? Icon(icon, size: radius * 0.9, color: foreground)
                  : Text(
                      _initials,
                      style: text.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w700,
                        fontSize: radius * 0.72,
                      ),
                    )),
      ),
    );
  }
}
