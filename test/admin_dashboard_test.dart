import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_application_1/models/profile.dart';
import 'package:flutter_application_1/providers/admin_reports_providers.dart';
import 'package:flutter_application_1/providers/profile_providers.dart';
import 'package:flutter_application_1/screens/admin_dashboard_screen.dart';
import 'package:flutter_application_1/services/admin_service.dart';
import 'package:flutter_application_1/theme/app_theme.dart';
import 'package:flutter_application_1/widgets/common/admin_guard.dart';

Widget _placeholder(String label) => Scaffold(body: Center(child: Text(label)));

AdminOverview _overview() => AdminOverview(
  profiles: 4,
  admins: 1,
  properties: 26,
  availableProperties: 24,
  unavailableProperties: 2,
  featuredProperties: 3,
  reports: 1,
  pendingRequests: 2,
  maintenanceRequests: 0,
  reviews: 5,
  messages: 8,
  averageRating: 4.5,
  propertiesByCity: const [
    AdminBreakdown('Bangalore', 9),
    AdminBreakdown('Mumbai', 4),
  ],
  propertiesByType: const [
    AdminBreakdown('rent', 19),
    AdminBreakdown('buy', 4),
  ],
  requestStatus: const [AdminBreakdown('pending', 2)],
);

List<AdminReport> _reports() => [
  AdminReport(
    id: 'r1',
    propertyId: 'p1',
    propertyTitle: 'Too-good apartment',
    reporterId: 'u2',
    reporterName: 'Asha',
    reason: 'Images do not match the property',
    createdAt: DateTime.utc(2026, 11, 29, 10),
  ),
];

(Widget, GoRouter) _host({
  required Profile? profile,
  AdminOverview? overview,
  List<AdminReport>? reports,
}) {
  final router = GoRouter(
    initialLocation: '/admin',
    routes: [
      GoRoute(
        path: '/admin',
        builder: (_, __) => const AdminGuard(child: AdminDashboardScreen()),
      ),
      GoRoute(
        path: '/admin/reports',
        builder: (_, __) => _placeholder('Reports route'),
      ),
      GoRoute(path: '/home', builder: (_, __) => _placeholder('Home route')),
      GoRoute(
        path: '/properties',
        builder: (_, __) => _placeholder('Properties route'),
      ),
      GoRoute(path: '/owner', builder: (_, __) => _placeholder('Owner route')),
    ],
  );

  return (
    ProviderScope(
      overrides: [
        profileProvider.overrideWith((ref) async => profile),
        adminOverviewProvider.overrideWith(
          (ref) async => overview ?? _overview(),
        ),
        adminReportsProvider.overrideWith((ref) async => reports ?? _reports()),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ),
    router,
  );
}

void main() {
  testWidgets('admin dashboard renders live counts and breakdowns', (
    tester,
  ) async {
    final (widget, router) = _host(
      profile: const Profile(id: 'admin', isAdmin: true),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();

    expect(find.text('Marketplace at a glance'), findsOneWidget);
    expect(find.text('1 TO REVIEW'), findsOneWidget);
    expect(find.text('Listings by city'), findsOneWidget);
    expect(find.text('Too-good apartment'), findsOneWidget);
    expect(find.text('Bangalore'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin quick action opens the report queue by URL', (
    tester,
  ) async {
    final (widget, router) = _host(
      profile: const Profile(id: 'admin', isAdmin: true),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Review reports'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review reports'));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/admin/reports');
  });

  testWidgets('non-admin sees an access screen instead of admin data', (
    tester,
  ) async {
    final (widget, router) = _host(
      profile: const Profile(id: 'user', isAdmin: false),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();

    expect(find.text('Admin access required'), findsOneWidget);
    expect(find.text('Marketplace at a glance'), findsNothing);
  });
}
