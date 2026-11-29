import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';

/// Compact feedback shown while the user types a new password.
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.score});

  /// Clamped 0-4 score from [FormValidators.passwordScore].
  final int score;

  static const _labels = ['', 'Weak', 'Fair', 'Good', 'Strong'];

  @override
  Widget build(BuildContext context) {
    final level = score.clamp(0, 4);
    final label = _labels[level];
    final palette = context.palette;
    final color = switch (level) {
      0 => Theme.of(context).colorScheme.outlineVariant,
      1 => palette.danger,
      2 => palette.warning,
      3 => Theme.of(context).colorScheme.primary,
      _ => palette.success,
    };

    return Semantics(
      label: 'Password strength: ${label.isEmpty ? 'not entered' : label}',
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: List.generate(4, (i) {
                final filled = i < level;
                return Expanded(
                  child: AnimatedContainer(
                    duration: AppDurations.normal,
                    margin: EdgeInsets.only(right: i == 3 ? 0 : AppSpacing.xs),
                    height: 4,
                    decoration: BoxDecoration(
                      color: filled ? color : color.withValues(alpha: 0.16),
                      borderRadius: AppRadius.rPill,
                    ),
                  ),
                );
              }),
            ),
            if (label.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
