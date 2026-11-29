import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/theme/app_theme.dart';
import 'package:flutter_application_1/widgets/common/app_components.dart';

void main() {
  testWidgets('PasswordStrengthMeter exposes its label to semantics', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: PasswordStrengthMeter(score: 4)),
      ),
    );

    expect(find.text('Strong'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label == 'Password strength: Strong',
      ),
      findsOneWidget,
    );
  });
}
