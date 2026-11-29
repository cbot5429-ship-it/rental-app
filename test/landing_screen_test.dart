import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_application_1/screens/landing_screen.dart';
import 'package:flutter_application_1/theme/app_theme.dart';
import 'package:flutter_application_1/widgets/common/app_components.dart';

void main() {
  testWidgets('landing page leads with the brand, not listings', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const LandingScreen()),
    );
    await tester.pump();

    expect(find.byType(AppLogo), findsWidgets);
    expect(find.text('Find a place that\nfeels like home.'), findsOneWidget);
    expect(find.text('Explore homes'), findsOneWidget);
    expect(find.text('Featured Listings'), findsNothing);
    expect(find.textContaining('₹'), findsNothing);
  });

  testWidgets('landing CTAs update the browser URL (declarative go)', (
    WidgetTester tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (_, __) => const LandingScreen()),
        GoRoute(
          path: '/properties',
          builder: (_, __) =>
              const Scaffold(body: Text('Properties placeholder')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Explore homes'));
    await tester.pumpAndSettle();

    // `context.push` leaves the URL at '/' by default, which is what makes
    // browser Back restore a stale stack. `context.go` keeps them in sync.
    expect(
      router.routeInformationProvider.value.uri.toString(),
      '/properties?type=rent',
    );
    expect(find.text('Properties placeholder'), findsOneWidget);
  });

  for (final size in <Size>[
    Size(360, 800), // phone
    Size(1440, 900), // desktop / web
  ]) {
    testWidgets('landing page renders cleanly at ${size.width.toInt()}px', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const LandingScreen()),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(AppLogo), findsWidgets);
      expect(find.text('Explore homes'), findsOneWidget);
    });
  }
}
