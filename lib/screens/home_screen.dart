import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart' show supabase;
import '../models/property_filter.dart';
import '../providers/favorites_providers.dart';
import '../providers/profile_providers.dart';
import '../providers/property_search_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_components.dart';
import '../widgets/property_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedTab = 1; // 0: Buy, 1: Rent, 2: Commercial
  String _lastSearch = '';
  bool _handledListingParam = false;
  final _searchCtrl = TextEditingController();

  final List<String> _tabs = ['Buy', 'Rent', 'Commercial'];
  final List<String> _placeholders = [
    'Search properties to buy...',
    'Search by locality, landmark or pincode',
    'Search commercial spaces...',
  ];

  @override
  void initState() {
    super.initState();
    _loadLastSearch();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _consumeListingResult(),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadLastSearch() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _lastSearch = prefs.getString('last_search') ?? '');
  }

  /// The add-property screen returns to `/home?listed=1`. Using a URL param
  /// instead of `Navigator.pop(result)` keeps GoRouter's stack and the browser
  /// history in sync, which matters on web when the Back button is used.
  void _consumeListingResult() {
    if (_handledListingParam || !mounted) return;
    final listed = GoRouterState.of(context).uri.queryParameters['listed'];
    if (listed != '1') return;

    _handledListingParam = true;
    showSuccessSnack(context, 'Property listed successfully!');
    // Remove the one-shot flag from the URL so Back/Forward cannot replay it.
    context.replace('/home');
  }

  String _listingTypeFor(int index) => switch (index) {
    0 => 'buy',
    1 => 'rent',
    _ => 'commercial',
  };

  void _navigateToSearch(String query) {
    final listingType = _listingTypeFor(_selectedTab);
    context.go(
      Uri(
        path: '/properties',
        queryParameters: {'q': query, 'type': listingType},
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final user = supabase.auth.currentUser;
    final name = user?.email?.split('@').first ?? 'User';
    final isAdmin = ref.watch(profileProvider).value?.isAdmin ?? false;
    final listingType = _listingTypeFor(_selectedTab);

    // Carousel is intentionally independent of the global search filter.
    final featuredAsync = ref.watch(featuredPropertiesProvider(listingType));

    // Reorder the featured carousel when favorites change.
    ref.listen(favoritesProvider, (prev, next) {
      for (final type in ['rent', 'buy', 'commercial']) {
        ref.invalidate(featuredPropertiesProvider(type));
      }
    });

    return Scaffold(
      backgroundColor: context.palette.canvas,
      drawer: _buildDrawer(context, scheme, text, user, name, isAdmin: isAdmin),
      appBar: AppBar(title: const AppLogo(size: 28, showWordmark: true)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(featuredPropertiesProvider(listingType));
          await ref.read(featuredPropertiesProvider(listingType).future);
          await _loadLastSearch();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(AppRadius.xxl),
                    bottomRight: Radius.circular(AppRadius.xxl),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hello, $name 👋', style: text.headlineSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Find your perfect space in India.',
                      style: text.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Segmented tabs
                    Container(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainer,
                        borderRadius: AppRadius.rLg,
                      ),
                      child: Row(
                        children: List.generate(3, (index) {
                          final isActive = _selectedTab == index;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () {
                                // `listingType` from build() is stale here: it
                                // describes the *previous* tab. Derive the new
                                // type from the tapped index before setState.
                                final nextType = _listingTypeFor(index);
                                setState(() => _selectedTab = index);
                                ref
                                    .read(propertyFilterProvider.notifier)
                                    .state = PropertyFilter()
                                  ..listingType = nextType;
                              },
                              child: AnimatedContainer(
                                duration: AppDurations.normal,
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.md,
                                ),
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? scheme.surface
                                      : Colors.transparent,
                                  borderRadius: AppRadius.rLg,
                                  boxShadow: isActive
                                      ? [
                                          BoxShadow(
                                            color: context.palette.shadow,
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Text(
                                  _tabs[index],
                                  textAlign: TextAlign.center,
                                  style: text.labelLarge?.copyWith(
                                    fontWeight: isActive
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isActive
                                        ? scheme.primary
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Search bar + browse button
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (val) {
                              _navigateToSearch(val);
                              _searchCtrl.clear();
                            },
                            decoration: InputDecoration(
                              hintText: _placeholders[_selectedTab],
                              hintStyle: text.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                color: scheme.onSurfaceVariant,
                              ),
                              filled: true,
                              fillColor: scheme.surfaceContainer,
                              border: OutlineInputBorder(
                                borderRadius: AppRadius.rLg,
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.lg,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        FilledButton.icon(
                          onPressed: () {
                            _navigateToSearch(_searchCtrl.text);
                            _searchCtrl.clear();
                          },
                          icon: const Icon(Icons.travel_explore),
                          label: const Text('Browse'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.lg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    if (_lastSearch.isNotEmpty)
                      ActionChip(
                        avatar: Icon(
                          Icons.history,
                          size: 16,
                          color: scheme.primary,
                        ),
                        label: Text('Continue last search: "$_lastSearch"'),
                        onPressed: () => _navigateToSearch(_lastSearch),
                        backgroundColor: scheme.primaryContainer,
                        side: BorderSide.none,
                      ),
                  ],
                ),
              ),

              // Quick filters
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Explore by Category', style: text.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        _quickFilter(context, 'Apartment'),
                        _quickFilter(context, 'Gated Society'),
                        _quickFilter(context, 'Independent House/Villa'),
                        _quickFilter(context, 'Gated Community Villa'),
                      ],
                    ),
                  ],
                ),
              ),

              // Featured listings
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Featured Listings', style: text.titleMedium),
                    TextButton(
                      onPressed: () => _navigateToSearch(''),
                      child: const Text('See all'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              featuredAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  child: PropertyListSkeleton(),
                ),
                error: (_, _) => const Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  child: AppEmptyState(
                    compact: true,
                    icon: Icons.error_outline,
                    title: 'Could not load listings',
                  ),
                ),
                data: (filtered) {
                  if (filtered.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                      child: AppEmptyState(
                        compact: true,
                        icon: Icons.home_work_outlined,
                        title: 'No listings yet',
                        message: 'Be the first to list a property!',
                      ),
                    );
                  }
                  return SizedBox(
                    height: 320,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, i) => Container(
                        width: 260,
                        margin: const EdgeInsets.only(right: AppSpacing.md),
                        child: PropertyCard(
                          property: filtered[i],
                          onTap: () => context.go(
                            '/properties/${filtered[i].id}',
                            extra: filtered[i].toJson(),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/add-property'),
        icon: const Icon(Icons.add_home_work),
        label: const Text('List Property'),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
    );
  }

  Widget _buildDrawer(
    BuildContext context,
    ColorScheme scheme,
    TextTheme text,
    dynamic user,
    String name, {
    required bool isAdmin,
  }) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(name),
            accountEmail: Text(user?.email ?? ''),
            currentAccountPicture: CircleAvatar(
              backgroundColor: scheme.primaryContainer,
              child: Icon(Icons.person, color: scheme.onPrimaryContainer),
            ),
            decoration: BoxDecoration(color: scheme.primary),
          ),
          _drawerTile(
            context,
            icon: Icons.add_home_work,
            color: scheme.primary,
            title: 'List a Property',
            bold: true,
            onTap: () {
              Navigator.pop(context);
              context.go('/add-property');
            },
          ),
          const Divider(),
          _drawerTile(
            context,
            icon: Icons.inbox,
            title: 'Inbox',
            onTap: () {
              Navigator.pop(context);
              context.go('/inbox');
            },
          ),
          _drawerTile(
            context,
            icon: Icons.favorite,
            title: 'My Favorites',
            onTap: () {
              Navigator.pop(context);
              context.go('/favorites');
            },
          ),
          _drawerTile(
            context,
            icon: Icons.compare_arrows,
            title: 'Compare Properties',
            onTap: () {
              Navigator.pop(context);
              context.go('/compare');
            },
          ),
          _drawerTile(
            context,
            icon: Icons.assignment,
            title: 'My Rental Requests',
            onTap: () {
              Navigator.pop(context);
              context.go('/my-requests');
            },
          ),
          _drawerTile(
            context,
            icon: Icons.dashboard,
            title: 'Owner Dashboard',
            onTap: () {
              Navigator.pop(context);
              context.go('/owner');
            },
          ),
          if (isAdmin) ...[
            _drawerTile(
              context,
              icon: Icons.admin_panel_settings,
              title: 'Admin Dashboard',
              onTap: () {
                Navigator.pop(context);
                context.go('/admin');
              },
            ),
          ],
          const Divider(),
          _drawerTile(
            context,
            icon: Icons.person,
            title: 'My Profile',
            onTap: () {
              Navigator.pop(context);
              context.go('/profile');
            },
          ),
          _drawerTile(
            context,
            icon: Icons.logout,
            color: scheme.error,
            title: 'Logout',
            onTap: () {
              // Auth changes redirect at router level. Close the drawer first
              // or its modal barrier survives the redirect and blocks the
              // login page's buttons.
              Navigator.pop(context);
              supabase.auth.signOut();
            },
          ),
        ],
      ),
    );
  }

  Widget _drawerTile(
    BuildContext context, {
    required IconData icon,
    Color? color,
    required String title,
    bool bold = false,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final c = color ?? scheme.onSurface;
    return ListTile(
      leading: Icon(icon, color: c),
      title: Text(
        title,
        style: text.bodyMedium?.copyWith(
          color: c,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      onTap: onTap,
    );
  }

  Widget _quickFilter(BuildContext context, String label) {
    final scheme = Theme.of(context).colorScheme;
    return ActionChip(
      label: Text(label),
      onPressed: () => _navigateToSearch(label),
      backgroundColor: scheme.surface,
      side: BorderSide(color: scheme.outlineVariant),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.rSm),
    );
  }
}
