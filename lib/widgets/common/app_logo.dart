import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';

/// The app's brand mark, used on the landing page, auth screens and in the
/// navigation chrome.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 40, this.showWordmark = false});

  final double size;
  final bool showWordmark;

  static const String assetPath = 'assets/images/logo.jpg';

  @override
  Widget build(BuildContext context) {
    final mark = Semantics(
      label: 'Rental App logo',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.28),
        child: Image.asset(
          assetPath,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: AppSpacing.sm),
        Text(
          'Rental App',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}
