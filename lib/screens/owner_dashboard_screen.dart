import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../main.dart' show supabase;
import '../providers/owner_dashboard_providers.dart';
import '../providers/service_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/currency_format.dart';
import '../widgets/common/app_back_button.dart';
import '../widgets/common/app_components.dart';

class OwnerDashboardScreen extends ConsumerStatefulWidget {
  const OwnerDashboardScreen({super.key});
  @override
  ConsumerState<OwnerDashboardScreen> createState() =>
      _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends ConsumerState<OwnerDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _deleteProperty(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Property?'),
        content: const Text('This will permanently remove your listing.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await supabase.from('properties').delete().eq('id', id);
    if (!mounted) return;
    showSuccessSnack(context, 'Listing deleted');
    ref.invalidate(ownerDashboardProvider);
  }

  Future<void> _toggleAvailability(String id, bool current) async {
    await supabase
        .from('properties')
        .update({'is_available': !current})
        .eq('id', id);
    if (!mounted) return;
    showSuccessSnack(
      context,
      !current
          ? 'Listing marked as available'
          : 'Listing marked as unavailable',
    );
    ref.invalidate(ownerDashboardProvider);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(ownerDashboardProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Owner Dashboard'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'My Properties'),
            Tab(text: 'Maintenance'),
          ],
        ),
      ),
      body: async.when(
        loading: () => const AppLoading(label: 'Loading your dashboard'),
        error: (error, _) => AppErrorState(
          title: 'Could not load your dashboard',
          onRetry: () => ref.invalidate(ownerDashboardProvider),
        ),
        data: (data) => TabBarView(
          controller: _tabController,
          children: [
            _propertiesTab(data, context, ref),
            const _MaintenanceTab(),
          ],
        ),
      ),
    );
  }

  Widget _propertiesTab(
    OwnerDashboardData data,
    BuildContext context,
    WidgetRef ref,
  ) {
    final scheme = context.colors;
    final text = context.texts;

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(ownerDashboardProvider),
      child: AppContent(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    label: 'Total Listings',
                    value: '${data.properties.length}',
                    icon: Icons.home_work_outlined,
                    tone: scheme.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _StatCard(
                    label: 'Pending Requests',
                    value: '${data.pendingRequests}',
                    icon: Icons.inbox_outlined,
                    tone: context.palette.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(title: 'Manage Listings'),
            if (data.properties.isEmpty)
              const AppEmptyState(
                compact: true,
                icon: Icons.add_home_work_outlined,
                title: 'No listings yet',
                message: 'Use "List Property" to publish your first listing.',
              )
            else
              ...data.properties.map((property) {
                final images =
                    (property['images'] as List?)?.cast<String>() ?? [];
                return AppSurfaceCard(
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: AppRadius.rSm,
                        child: images.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: images.first,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: 64,
                                height: 64,
                                color: scheme.surfaceContainerHigh,
                                child: Icon(
                                  Icons.home,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              property['title'] ?? '',
                              style: text.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              '${formatINR((property['price_per_month'] as num?) ?? 0)}  •  '
                              '${property['view_count'] ?? 0} views',
                              style: text.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          switch (value) {
                            case 'delete':
                              _deleteProperty(property['id']);
                            case 'requests':
                              context.go('/owner/requests');
                            case 'view':
                              context.go(
                                '/properties/${property['id']}',
                                extra: property,
                              );
                            case 'toggle':
                              _toggleAvailability(
                                property['id'],
                                property['is_available'] == true,
                              );
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'view',
                            child: Text('View listing'),
                          ),
                          PopupMenuItem(
                            value: 'toggle',
                            child: Text(
                              property['is_available'] == true
                                  ? 'Mark unavailable'
                                  : 'Mark available',
                            ),
                          ),
                          PopupMenuItem(
                            value: 'requests',
                            child: Text('View requests'),
                          ),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final text = context.texts;
    return AppSurfaceCard(
      color: tone.withValues(alpha: 0.10),
      borderColor: tone.withValues(alpha: 0.20),
      elevated: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tone, size: 26),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: text.headlineSmall?.copyWith(
              color: tone,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: text.labelSmall?.copyWith(
              color: context.colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MaintenanceTab extends ConsumerStatefulWidget {
  const _MaintenanceTab();

  @override
  ConsumerState<_MaintenanceTab> createState() => _MaintenanceTabState();
}

class _MaintenanceTabState extends ConsumerState<_MaintenanceTab> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(maintenanceServiceProvider).getOwnerRequests();
  }

  void _refresh() => setState(
    () => _future = ref.read(maintenanceServiceProvider).getOwnerRequests(),
  );

  Future<void> _resolve(String id) async {
    await ref.read(maintenanceServiceProvider).resolveRequest(id);
    if (!mounted) return;
    showSuccessSnack(context, 'Marked as resolved');
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.texts;

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppLoading();
        }
        final items = snapshot.data ?? [];
        if (items.isEmpty) {
          return const AppEmptyState(
            icon: Icons.build_circle_outlined,
            title: 'No maintenance requests',
            message: 'Tenants have not reported any issues.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: AppContent(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, i) {
                final request = items[i];
                final isPending = request['status'] == 'pending';

                return AppSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              request['properties']?['title'] ?? 'Property',
                              style: text.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          AppStatusChip.fromStatus(
                            (request['status'] ?? 'pending').toString(),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'From: ${request['profiles']?['full_name'] ?? 'Client'}',
                        style: text.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '"${request['issue']}"',
                        style: text.bodySmall?.copyWith(
                          color: palette.danger,
                          height: 1.4,
                        ),
                      ),
                      if (isPending) ...[
                        const SizedBox(height: AppSpacing.md),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.tonalIcon(
                            onPressed: () => _resolve(request['id']),
                            icon: const Icon(Icons.check, size: 18),
                            label: const Text('Resolve'),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
