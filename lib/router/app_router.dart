import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/property.dart';
import '../providers/password_recovery.dart';
import '../providers/service_providers.dart';
import '../screens/add_property_screen.dart';
import '../screens/admin_dashboard_screen.dart';
import '../screens/admin_reports_screen.dart';
import '../screens/auth_screens.dart';
import '../screens/chat_screen.dart';
import '../screens/compare_screen.dart';
import '../screens/favorites_screen.dart';
import '../screens/full_screen_gallery.dart';
import '../screens/home_screen.dart';
import '../screens/inbox_screen.dart';
import '../screens/incoming_requests_screen.dart';
import '../screens/landing_screen.dart';
import '../screens/my_requests_screen.dart';
import '../screens/owner_dashboard_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/property_detail_screen.dart';
import '../screens/reset_password_screen.dart';
import '../screens/property_list_screen.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_components.dart';

/// Notifies [GoRouter] whenever the Supabase auth state changes so redirects
/// (login -> home, logout -> login) happen without a manual navigation call.

final ValueNotifier<int> authRevision = ValueNotifier<int>(0);

void initAuthListener() {
  Supabase.instance.client.auth.onAuthStateChange.listen((data) {
    authRevision.value++;
    if (data.event == AuthChangeEvent.passwordRecovery) {
      passwordRecoveryMode.value = true;
    }
    if (data.event == AuthChangeEvent.signedOut) {
      passwordRecoveryMode.value = false;
    }
  });
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  refreshListenable: authRevision,
  redirect: (context, state) {
    final session = Supabase.instance.client.auth.currentSession;
    final loggedIn = session != null;
    final location = state.matchedLocation;
    final loggingIn = location == '/login' || location == '/signup';

    // A stale recovery flag must never trap a signed-out user.
    if (!loggedIn) {
      passwordRecoveryMode.value = false;
    }
    if (passwordRecoveryMode.value && location != '/reset-password') {
      return '/reset-password';
    }
    if (!passwordRecoveryMode.value && location == '/reset-password') {
      return loggedIn ? '/' : '/login';
    }
    // The landing page is public: first-time visitors can understand the app
    // before they are asked to sign in.
    final isPublic = location == '/' || loggingIn;

    if (!loggedIn && !isPublic) {
      // Remember where the user was headed so signing in resumes their flow
      // instead of dropping them back at the landing page.
      return '/login?from=${Uri.encodeComponent(state.uri.toString())}';
    }
    if (loggedIn && loggingIn) {
      final from = state.uri.queryParameters['from'];
      if (from != null && from.startsWith('/') && !from.startsWith('//')) {
        return from;
      }
      return '/';
    }
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/signup', builder: (context, state) => const SignUpScreen()),
    GoRoute(
      path: '/reset-password',
      builder: (context, state) => const ResetPasswordScreen(),
    ),
    GoRoute(path: '/', builder: (context, state) => const LandingScreen()),
    GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
    GoRoute(
      path: '/properties',
      builder: (context, state) {
        final q = state.uri.queryParameters['q'] ?? '';
        final type = state.uri.queryParameters['type'] ?? 'rent';
        return PropertyListScreen(initialQuery: q, listingType: type);
      },
    ),
    GoRoute(
      path: '/properties/:id',
      builder: (context, state) {
        final extra = state.extra;
        Property? property;
        if (extra is Property) {
          property = extra;
        } else if (extra is Map<String, dynamic>) {
          property = Property.fromJson(extra);
        }
        if (property != null) {
          return PropertyDetailScreen(property: property);
        }
        final id = state.pathParameters['id']!;
        return _PropertyDetailLoader(id: id);
      },
    ),
    GoRoute(
      path: '/properties/:id/gallery',
      builder: (context, state) {
        final extra = state.extra;
        final data = extra is Map<String, dynamic>
            ? extra
            : <String, dynamic>{};
        final images = data['images'];
        return FullScreenGallery(
          images: images is List
              ? images.map((e) => e.toString()).toList()
              : const <String>[],
          initialIndex: data['index'] as int? ?? 0,
          propertyId: state.pathParameters['id']!,
          propertyJson: data['property'] as Map<String, dynamic>?,
        );
      },
    ),
    GoRoute(
      path: '/favorites',
      builder: (context, state) => const FavoritesScreen(),
    ),
    GoRoute(path: '/inbox', builder: (context, state) => const InboxScreen()),
    GoRoute(
      path: '/chat/:id',
      builder: (context, state) {
        final extra = state.extra;
        String otherName = 'Owner';
        if (extra is Map<String, dynamic>) {
          otherName = extra['otherName']?.toString() ?? otherName;
        }
        return ChatScreen(
          conversationId: state.pathParameters['id']!,
          otherName: otherName,
        );
      },
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/owner',
      builder: (context, state) => const OwnerDashboardScreen(),
    ),
    GoRoute(
      path: '/owner/requests',
      builder: (context, state) => const IncomingRequestsScreen(),
    ),
    GoRoute(
      path: '/my-requests',
      builder: (context, state) => const MyRequestsScreen(),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) =>
          const AdminGuard(child: AdminDashboardScreen()),
    ),
    GoRoute(
      path: '/admin/reports',
      builder: (context, state) =>
          const AdminGuard(child: AdminReportsScreen()),
    ),
    GoRoute(
      path: '/compare',
      builder: (context, state) {
        final extra = state.extra;
        final list = extra is List
            ? extra.cast<Map<String, dynamic>>()
            : <Map<String, dynamic>>[];
        return CompareScreen(properties: list);
      },
    ),
    GoRoute(
      path: '/add-property',
      builder: (context, state) => const AddPropertyScreen(),
    ),
  ],
);

/// Fetches a property by id for deep-linked routes, then shows the detail screen.
class _PropertyDetailLoader extends ConsumerStatefulWidget {
  const _PropertyDetailLoader({required this.id});
  final String id;

  @override
  ConsumerState<_PropertyDetailLoader> createState() =>
      _PropertyDetailLoaderState();
}

class _PropertyDetailLoaderState extends ConsumerState<_PropertyDetailLoader> {
  late Future<Property> _future;

  @override
  void initState() {
    super.initState();
    _future = _fetch();
  }

  Future<Property> _fetch() async {
    final row = await ref.read(propertyQueryServiceProvider).byId(widget.id);
    return Property.fromJson(row);
  }

  void _retry() => setState(() => _future = _fetch());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Property>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.go('/properties'),
              ),
              title: const Text('Property'),
            ),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load this listing.'),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: _retry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }
        return PropertyDetailScreen(property: snapshot.data!);
      },
    );
  }
}
