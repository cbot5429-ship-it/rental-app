import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';

/// Kind of feedback a snackbar carries.
enum AppSnackKind { info, success, error }

/// Shows a themed snackbar.
///
/// Replaces `SnackBar(backgroundColor: Colors.red)` style calls so feedback
/// matches the palette and is legible in dark mode.
void showAppSnack(
  BuildContext context,
  String message, {
  AppSnackKind kind = AppSnackKind.info,
  Duration duration = const Duration(seconds: 3),
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  final palette = context.palette;
  final scheme = context.colors;

  final Color background = switch (kind) {
    AppSnackKind.success => palette.success,
    AppSnackKind.error => palette.danger,
    AppSnackKind.info => scheme.inverseSurface,
  };

  // Pick black or white text based on the background's actual luminance so
  // light-toned dark-mode status colours stay readable.
  final Color foreground =
      ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? Colors.white
      : Colors.black.withValues(alpha: 0.87);

  final IconData icon = switch (kind) {
    AppSnackKind.success => Icons.check_circle_outline,
    AppSnackKind.error => Icons.error_outline,
    AppSnackKind.info => Icons.info_outline,
  };

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: duration,
        backgroundColor: background,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.rMd),
        content: Row(
          children: [
            Icon(icon, size: 20, color: foreground),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: foreground, fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
}

/// Convenience wrappers so call sites read as intent, not styling.
void showSuccessSnack(BuildContext context, String message) =>
    showAppSnack(context, message, kind: AppSnackKind.success);

void showErrorSnack(BuildContext context, String message) =>
    showAppSnack(context, message, kind: AppSnackKind.error);
