import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/favorites_providers.dart';
import '../providers/service_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_back_button.dart';
import '../widgets/common/app_components.dart';
import '../widgets/property_card.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(favoritesProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('My Favorites'),
      ),
      body: async.when(
        loading: () => const AppLoading(),
        error: (error, _) =>
            AppErrorState(onRetry: () => ref.invalidate(favoritesProvider)),
        data: (items) {
          if (items.isEmpty) {
            return const AppEmptyState(
              icon: Icons.favorite_border,
              title: 'No saved properties',
              message: 'Tap the heart on a listing and it will show up here.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(favoritesProvider),
            child: AppContent(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.lg),
                itemBuilder: (context, i) {
                  final property = items[i];
                  return Dismissible(
                    key: ValueKey(property.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: AppSpacing.xl),
                      decoration: BoxDecoration(
                        color: context.palette.danger,
                        borderRadius: AppRadius.rXl,
                      ),
                      child: const Icon(
                        Icons.delete_outline,
                        color: Colors.white,
                      ),
                    ),
                    confirmDismiss: (_) async {
                      return await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Remove from favorites?'),
                          content: Text(
                            'Remove "${property.title}" from your saved list?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: const Text('Remove'),
                            ),
                          ],
                        ),
                      );
                    },
                    onDismissed: (_) async {
                      await ref
                          .read(favoriteServiceProvider)
                          .toggle(property.id);
                      ref.invalidate(favoritesProvider);
                      if (context.mounted) {
                        showSuccessSnack(context, 'Removed from favorites');
                      }
                    },
                    child: PropertyCard(
                      property: property,
                      onTap: () => context.go(
                        '/properties/${property.id}',
                        extra: property.toJson(),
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
