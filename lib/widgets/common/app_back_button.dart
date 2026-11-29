import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// A consistent back button for top-level routes.

///

/// Because the app navigates with `context.go()` (which replaces the stack),

/// the system back button is usually unavailable. This button always navigates

/// to [to] (defaults to home).

class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.to = '/home', this.tooltip = 'Back'});

  final String to;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      tooltip: tooltip,
      onPressed: () => context.go(to),
    );
  }
}
