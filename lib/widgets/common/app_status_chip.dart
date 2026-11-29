import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';

/// Visual tone for a status pill.
enum AppStatusTone { pending, approved, rejected, resolved, neutral, info }

/// Small pill that communicates a record's state.
///
/// The colour always comes from [AppPalette], so pending/approved/rejected
/// look right in dark mode too (the old code used `Colors.green` on a dark
/// surface, which was close to unreadable).
class AppStatusChip extends StatelessWidget {
  const AppStatusChip({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
  });

  /// Builds a chip from a database status string such as `approved`.
  factory AppStatusChip.fromStatus(String status, {Key? key, IconData? icon}) {
    final normalised = status.trim().toLowerCase();
    final tone = switch (normalised) {
      'approved' || 'accepted' || 'active' => AppStatusTone.approved,
      'rejected' ||
      'declined' ||
      'cancelled' ||
      'canceled' => AppStatusTone.rejected,
      'pending' || 'requested' || 'in_review' => AppStatusTone.pending,
      'resolved' || 'completed' || 'done' => AppStatusTone.resolved,
      _ => AppStatusTone.neutral,
    };
    return AppStatusChip(
      key: key,
      label: normalised.replaceAll('_', ' ').toUpperCase(),
      tone: tone,
      icon: icon,
    );
  }

  final String label;
  final AppStatusTone tone;
  final IconData? icon;

  Color _foreground(BuildContext context) {
    final palette = context.palette;
    return switch (tone) {
      AppStatusTone.approved || AppStatusTone.resolved => palette.success,
      AppStatusTone.rejected => palette.danger,
      AppStatusTone.pending => palette.warning,
      AppStatusTone.info => context.colors.primary,
      AppStatusTone.neutral => context.colors.onSurfaceVariant,
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = _foreground(context);
    final text = context.texts;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs + 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadius.rPill,
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: text.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}
