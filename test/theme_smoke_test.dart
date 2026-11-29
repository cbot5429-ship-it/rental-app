import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/theme/app_theme.dart';
import 'package:flutter_application_1/theme/app_colors.dart';
import 'package:flutter_application_1/theme/app_spacing.dart';

void main() {
  testWidgets('AppTheme builds in light and dark without throwing', (
    tester,
  ) async {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Hello', style: theme.textTheme.headlineMedium),
                  Container(
                    width: AppSpacing.xl,
                    height: AppSpacing.xl,
                    decoration: BoxDecoration(
                      color: theme.extension<AppPalette>()!.canvas,
                      borderRadius: AppRadius.rLg,
                      boxShadow: AppElevation.card(
                        theme.extension<AppPalette>()!.shadow,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(onPressed: () {}, child: const Text('Tap')),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(onPressed: () {}, child: const Text('Tap')),
                  const SizedBox(height: AppSpacing.sm),
                  const Chip(label: Text('rent')),
                  const SizedBox(height: AppSpacing.sm),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'a', label: Text('A')),
                    ],
                    selected: const {'a'},
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const TextField(
                    decoration: InputDecoration(hintText: 'hint'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Card(child: Text('card')),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
