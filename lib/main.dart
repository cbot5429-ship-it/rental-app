import 'dart:async';
import 'dart:developer' as developer;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';

// Global notifier: the app listens to this to know when to switch themes.
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.system);

/// Supabase settings come from compile-time environment variables so the same
/// source can target dev / staging / production:
///
/// ```sh
/// flutter run \
///   --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
///   --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
/// ```
///
/// The defaults keep plain `flutter run` working for local development. The
/// publishable key is designed to be shipped in client apps; it is not a
/// secret. RLS — not key obscurity — is what protects the data.
const String supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://dbxsriopvtqdddbuysek.supabase.co',
);
const String supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_1NZ66jkf6WF2vrB9p3mT5A__kxWLRme',
);

final supabase = Supabase.instance.client;

/// Single place to forward uncaught errors. Hook up Sentry / Crashlytics here
/// later; for now errors are logged with a stable name so they are searchable
/// in DevTools and device logs.
void reportError(Object error, StackTrace stack) {
  developer.log(
    'Uncaught app error',
    name: 'rental_app',
    error: error,
    stackTrace: stack,
  );
}

Future<void> main() async {
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Framework errors (build/layout exceptions) still paint the red error
    // screen in debug builds, but are logged in the same place as async
    // errors escaping the zone.
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      reportError(details.exception, details.stack ?? StackTrace.empty);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      reportError(error, stack);
      return true;
    };

    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
    );

    initAuthListener();

    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString('app_theme');
    if (savedTheme == 'light') themeNotifier.value = ThemeMode.light;
    if (savedTheme == 'dark') themeNotifier.value = ThemeMode.dark;

    runApp(const ProviderScope(child: MyApp()));
  }, reportError);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, currentMode, _) {
        return MaterialApp.router(
          title: 'Rental App',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: currentMode,
          routerConfig: appRouter,
        );
      },
    );
  }
}
