import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';

/// Constrains page content to a readable width on tablets and web.
///
/// On phones the constraint is wider than the viewport, so this is a no-op
/// and costs nothing. On wide screens it keeps text from stretching edge to
/// edge, which is the main thing that makes a phone-first app look broken in
/// a browser window.
class AppContent extends StatelessWidget {
  const AppContent({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.contentMaxWidth,
    this.padding = EdgeInsets.zero,
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
