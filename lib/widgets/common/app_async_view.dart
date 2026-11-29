import 'package:flutter/material.dart';

import 'app_empty_state.dart';
import 'app_error_state.dart';
import 'app_loading.dart';

/// One place that turns a [Future] into loading / error / empty / data UI.
///
/// Every list screen used to repeat the same `FutureBuilder` + spinner +
/// `if (items.isEmpty)` block. Centralising it means a failure can no longer
/// be mistaken for an empty list, and the states stay visually consistent.
class AppAsyncView<T> extends StatelessWidget {
  const AppAsyncView({
    super.key,
    required this.future,
    required this.builder,
    this.isEmpty,
    this.empty,
    this.onRetry,
    this.loading,
    this.errorBuilder,
  });

  /// The future to watch. Pass a new instance to refetch.
  final Future<T>? future;

  /// Builds the success state.
  final Widget Function(BuildContext context, T data) builder;

  /// Whether the resolved data should be treated as "nothing to show".
  final bool Function(T data)? isEmpty;

  /// Shown when [isEmpty] returns true (or when the future resolves to null).
  final Widget? empty;

  /// Retry callback for the default error state.
  final VoidCallback? onRetry;

  /// Overrides the default spinner.
  final Widget? loading;

  /// Overrides the default error state.
  final Widget Function(BuildContext context, Object error)? errorBuilder;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return loading ?? const AppLoading();
        }

        if (snapshot.hasError) {
          return errorBuilder?.call(context, snapshot.error!) ??
              AppErrorState(onRetry: onRetry);
        }

        final data = snapshot.data;
        if (data == null) {
          return empty ??
              const AppEmptyState(
                icon: Icons.inbox_outlined,
                title: 'Nothing here yet',
              );
        }

        if (isEmpty?.call(data) ?? false) {
          return empty ??
              const AppEmptyState(
                icon: Icons.inbox_outlined,
                title: 'Nothing here yet',
              );
        }

        return builder(context, data);
      },
    );
  }
}
