import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/theme/app_theme.dart';
import 'package:flutter_application_1/widgets/common/app_components.dart';

Widget _host(ThemeData theme, Widget child) {
  return MaterialApp(
    theme: theme,
    home: Scaffold(body: child),
  );
}

void main() {
  for (final entry in {
    'light': AppTheme.light,
    'dark': AppTheme.dark,
  }.entries) {
    testWidgets('shared components render in ${entry.key}', (tester) async {
      final theme = entry.value;

      await tester.pumpWidget(
        _host(
          theme,
          SingleChildScrollView(
            child: Column(
              children: const [
                AppSectionHeader(title: 'Section', subtitle: 'Subtitle'),
                AppSurfaceCard(child: Text('Card body')),
                AppLoading(label: 'Loading'),
                AppEmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'Nothing here',
                  message: 'Try a different search.',
                ),
                AppErrorState(message: 'Network unavailable', onRetry: _noop),
                AppStatusChip(label: 'PENDING', tone: AppStatusTone.pending),
                AppStatusChip(label: 'APPROVED', tone: AppStatusTone.approved),
                AppStatusChip(label: 'REJECTED', tone: AppStatusTone.rejected),
                AppAvatar(name: 'Ada Lovelace'),
                AppContent(child: Text('Constrained')),
                SizedBox(height: 120, child: AppSkeleton(height: 20)),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Section'), findsOneWidget);
      expect(find.text('Card body'), findsOneWidget);
      expect(find.text('PENDING'), findsOneWidget);
      expect(find.text('AL'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('AppAsyncView shows empty state for an empty list', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        AppTheme.light,
        AppAsyncView<List<String>>(
          future: Future.value(const <String>[]),
          isEmpty: (data) => data.isEmpty,
          empty: const AppEmptyState(
            icon: Icons.search_off,
            title: 'No matches',
          ),
          builder: (context, data) => Text('${data.length} results'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('No matches'), findsOneWidget);
  });

  testWidgets('AppAsyncView shows data when the future resolves', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        AppTheme.light,
        AppAsyncView<List<String>>(
          future: Future.value(const ['a', 'b']),
          isEmpty: (data) => data.isEmpty,
          builder: (context, data) => Text('${data.length} results'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('2 results'), findsOneWidget);
  });

  testWidgets('AppAsyncView shows error state and retry', (tester) async {
    var retried = 0;
    final completer = Completer<List<String>>();
    await tester.pumpWidget(
      _host(
        AppTheme.light,
        AppAsyncView<List<String>>(
          future: completer.future,
          onRetry: () => retried++,
          builder: (context, data) => const Text('ok'),
        ),
      ),
    );

    completer.completeError(Exception('boom'));
    await tester.pumpAndSettle();
    expect(find.text('Something went wrong'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    expect(retried, 1);
  });

  test('FormValidators.passwordStrong enforces the signup policy', () {
    expect(FormValidators.passwordStrong('Abcdef1'), isNull);
    expect(
      FormValidators.passwordStrong('abcdefg'),
      'Password must contain an uppercase letter',
    );
    expect(
      FormValidators.passwordStrong('ABCDEF'),
      'Password must contain a number',
    );
    expect(
      FormValidators.passwordStrong('Ab1'),
      'Password must be at least 6 characters',
    );
  });

  test('FormValidators.passwordScore scales with password quality', () {
    expect(FormValidators.passwordScore(''), 0);
    expect(FormValidators.passwordScore('abcdef'), 1);
    expect(FormValidators.passwordScore('Abcdef1'), 3);
    expect(FormValidators.passwordScore('Abcdef1!'), 4);
    expect(FormValidators.passwordScore('Abcdefg1!XYZ'), 4);
  });

  testWidgets('AppStatusChip.fromStatus maps database strings', (tester) async {
    await tester.pumpWidget(
      _host(
        AppTheme.light,
        Column(
          children: [
            AppStatusChip.fromStatus('approved'),
            AppStatusChip.fromStatus('pending'),
            AppStatusChip.fromStatus('rejected'),
          ],
        ),
      ),
    );

    expect(find.text('APPROVED'), findsOneWidget);
    expect(find.text('PENDING'), findsOneWidget);
    expect(find.text('REJECTED'), findsOneWidget);
  });
}

void _noop() {}
