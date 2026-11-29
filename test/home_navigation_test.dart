import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:flutter_application_1/models/profile.dart';
import 'package:flutter_application_1/models/property_filter.dart';
import 'package:flutter_application_1/providers/profile_providers.dart';
import 'package:flutter_application_1/providers/service_providers.dart';
import 'package:flutter_application_1/screens/home_screen.dart';
import 'package:flutter_application_1/services/property_query_service.dart';
import 'package:flutter_application_1/theme/app_theme.dart';

class _FakePropertyQueryService extends PropertyQueryService {
  _FakePropertyQueryService(super.client);

  @override
  Future<List<Map<String, dynamic>>> featured(String listingType) async => [];

  @override
  Future<List<Map<String, dynamic>>> search(
    PropertyFilter f, {
    int offset = 0,
    int limit = 20,
  }) async => [];
}

Widget _host(GoRouter router) {
  return ProviderScope(
    overrides: [
      profileProvider.overrideWith((ref) async => const Profile(id: 'u1')),
      propertyQueryServiceProvider.overrideWithValue(
        _FakePropertyQueryService(Supabase.instance.client),
      ),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

GoRouter _router() => GoRouter(
  initialLocation: '/home',
  routes: [
    GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
    GoRoute(
      path: '/properties',
      builder: (_, __) => const Scaffold(body: Text('Properties')),
    ),
  ],
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const MethodChannel('plugins.flutter.io/shared_preferences')
        .setMockMethodCallHandler((call) async {
          if (call.method == 'getAll') return <String, Object>{};
          return null;
        });
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      publishableKey: 'sb_publishable_test',
    );
  });

  testWidgets('tapping Buy keeps the rest of Home responsive', (tester) async {
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(_host(router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buy'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Rent'), findsOneWidget);

    // A second tap must still work: this is what fails when a modal barrier
    // is accidentally left above the page.
    await tester.tap(find.text('Rent'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/properties');
  });
}
