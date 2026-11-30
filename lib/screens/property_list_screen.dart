import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/property.dart';
import '../models/property_filter.dart';
import '../providers/compare_providers.dart';
import '../providers/favorites_providers.dart';
import '../providers/profile_providers.dart';
import '../providers/property_search_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_back_button.dart';
import '../widgets/common/app_components.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/property_card.dart';

class PropertyListScreen extends ConsumerStatefulWidget {
  final String initialQuery;
  final String listingType;
  const PropertyListScreen({
    super.key,
    required this.initialQuery,
    required this.listingType,
  });

  @override
  ConsumerState<PropertyListScreen> createState() => _PropertyListScreenState();
}

class _PropertyListScreenState extends ConsumerState<PropertyListScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollController = ScrollController();
  bool _gridView = false;
  bool _showBackToTop = false;
  bool _profilePromptShown = false;

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = widget.initialQuery;
    _scrollController.addListener(() {
      final show = _scrollController.offset > 500;
      if (show != _showBackToTop) setState(() => _showBackToTop = show);

      // Fetch the next page when the user is within 400px of the bottom.
      if (_scrollController.position.extentAfter < 400 &&
          ref.read(propertyListProvider.notifier).hasMore) {
        unawaited(ref.read(propertyListProvider.notifier).loadMore());
      }
    });
    // Seed the filter provider from the route parameters.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(propertyFilterProvider.notifier).state = PropertyFilter()
        ..listingType = widget.listingType
        ..searchQuery = widget.initialQuery;
    });
    _saveSearch(widget.initialQuery);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _saveSearch(String query) async {
    if (query.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_search', query);
  }

  void _submitSearch() {
    ref.read(propertyFilterProvider.notifier).state = ref
        .read(propertyFilterProvider)
        .copyWith(searchQuery: _searchCtrl.text);
    _saveSearch(_searchCtrl.text);
  }

  Future<void> _promptCompleteProfile() async {
    if (!mounted) return;
    final go = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Complete your profile'),
        content: const Text(
          'Please add your name and phone number before browsing properties.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Later'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Complete profile'),
          ),
        ],
      ),
    );
    if (go == true && mounted) context.go('/profile');
  }

  Future<void> _openFilters() async {
    final current = ref.read(propertyFilterProvider);
    final result = await showFilterSheet(context, current);
    if (result != null) {
      ref.read(propertyFilterProvider.notifier).state = result;
    }
  }

  Future<void> _toggleCompare(Property property) async {
    final result = await ref.read(compareProvider.notifier).toggle(property);
    if (!mounted) return;
    if (result == null) {
      showAppSnack(context, 'You can compare up to 3 properties.');
    }
  }

  void _openCompare() {
    final compareList = ref.read(compareProvider).value ?? const <Property>[];
    if (compareList.length >= 2) {
      context.go(
        '/compare',
        extra: compareList.map((p) => p.toJson()).toList(),
      );
    } else {
      showAppSnack(context, 'Select at least 2 properties to compare.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final async = ref.watch(propertyListProvider);
    final loadingMore = ref.watch(propertyListLoadingMoreProvider);
    final compareList = ref.watch(compareProvider).value ?? const <Property>[];

    // Reorder the list when favorites change so favourited items jump ahead.
    ref.listen(favoritesProvider, (prev, next) {
      ref.invalidate(propertyListProvider);
    });

    // Prompt signed-in users with an incomplete profile before browsing.
    final profile = ref.watch(profileProvider).valueOrNull;
    if (profile != null &&
        !_profilePromptShown &&
        (profile.fullName == null ||
            profile.fullName!.trim().isEmpty ||
            profile.phone == null ||
            profile.phone!.trim().isEmpty)) {
      _profilePromptShown = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _promptCompleteProfile(),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: TextField(
          controller: _searchCtrl,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _submitSearch(),
          decoration: InputDecoration(
            hintText: 'Search locality, name or pincode...',
            filled: true,
            fillColor: scheme.surfaceContainerHigh,
            prefixIcon: const Icon(Icons.search, size: 20),
            contentPadding: EdgeInsets.zero,
            border: OutlineInputBorder(
              borderRadius: AppRadius.rMd,
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search),
            onPressed: _submitSearch,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            tooltip: 'Sort',
            onSelected: (v) => ref.read(propertyFilterProvider.notifier).state =
                ref.read(propertyFilterProvider).copyWith(sortBy: v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'newest', child: Text('Newest first')),
              PopupMenuItem(
                value: 'price_asc',
                child: Text('Price: Low to High'),
              ),
              PopupMenuItem(
                value: 'price_desc',
                child: Text('Price: High to Low'),
              ),
              PopupMenuItem(value: 'beds', child: Text('Most bedrooms')),
            ],
          ),
          IconButton(
            tooltip: _gridView ? 'List view' : 'Grid view',
            icon: Icon(_gridView ? Icons.view_list : Icons.grid_view),
            onPressed: () => setState(() => _gridView = !_gridView),
          ),
          IconButton(
            tooltip: 'Filters',
            icon: Badge(
              isLabelVisible: ref.watch(propertyFilterProvider).activeCount > 0,
              label: Text('${ref.watch(propertyFilterProvider).activeCount}'),
              child: const Icon(Icons.tune),
            ),
            onPressed: _openFilters,
          ),
          IconButton(
            tooltip: 'Compare',
            icon: Badge(
              isLabelVisible: compareList.isNotEmpty,
              label: Text('${compareList.length}'),
              child: const Icon(Icons.compare_arrows),
            ),
            onPressed: _openCompare,
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      floatingActionButton: _showBackToTop
          ? FloatingActionButton.small(
              tooltip: 'Back to top',
              onPressed: () => _scrollController.animateTo(
                0,
                duration: AppDurations.normal,
                curve: Curves.easeOut,
              ),
              child: const Icon(Icons.arrow_upward),
            )
          : null,
      body: async.when(
        loading: () => const AppContent(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: PropertyListSkeleton(),
        ),
        error: (error, _) => AppErrorState(
          title: 'Could not load listings',
          message: 'Check your connection and try again.',
          onRetry: () =>
              unawaited(ref.read(propertyListProvider.notifier).refresh()),
        ),
        data: (properties) {
          if (properties.isEmpty) {
            return AppEmptyState(
              icon: Icons.search_off,
              title: 'No properties match your search',
              message: 'Try a different locality, or clear a few filters.',
              action: OutlinedButton.icon(
                onPressed: _openFilters,
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Adjust filters'),
              ),
            );
          }
          return AppContent(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(propertyListProvider.notifier).refresh(),
              child: _gridView
                  ? GridView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.only(
                        top: AppSpacing.lg,
                        bottom: AppSpacing.xxl,
                        left: AppSpacing.lg,
                        right: AppSpacing.lg,
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: AppSpacing.md,
                            mainAxisSpacing: AppSpacing.md,
                            childAspectRatio: 0.68,
                          ),
                      itemCount: properties.length + (loadingMore ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == properties.length) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(AppSpacing.md),
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          );
                        }
                        final property = properties[i];
                        final isSelected = compareList.any(
                          (e) => e.id == property.id,
                        );
                        return GestureDetector(
                          onLongPress: () => _toggleCompare(property),
                          child: AnimatedContainer(
                            duration: AppDurations.fast,
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.rXl,
                              border: isSelected
                                  ? Border.all(
                                      color: context.colors.primary,
                                      width: 2,
                                    )
                                  : null,
                            ),
                            child: PropertyCard(
                              property: property,
                              onTap: () => context.go(
                                '/properties/${property.id}',
                                extra: property.toJson(),
                              ),
                            ),
                          ),
                        );
                      },
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.only(
                        top: AppSpacing.lg,
                        bottom: AppSpacing.xxl,
                      ),
                      itemCount: properties.length + (loadingMore ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == properties.length) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(AppSpacing.md),
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          );
                        }
                        final property = properties[i];
                        final isSelected = compareList.any(
                          (e) => e.id == property.id,
                        );

                        return GestureDetector(
                          onLongPress: () => _toggleCompare(property),
                          child: AnimatedContainer(
                            duration: AppDurations.fast,
                            margin: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: AppRadius.rXl,
                              border: isSelected
                                  ? Border.all(
                                      color: context.colors.primary,
                                      width: 2,
                                    )
                                  : null,
                            ),
                            child: PropertyCard(
                              property: property,
                              onTap: () => context.go(
                                '/properties/${property.id}',
                                extra: property.toJson(),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          );
        },
      ),
    );
  }
}
