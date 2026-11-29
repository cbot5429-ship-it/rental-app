import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/admin_reports_providers.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_back_button.dart';
import '../widgets/common/app_components.dart';

/// Phase 4 operations home. Everything on this screen comes from the
/// admin-only RPCs, so it stays empty/inaccessible for ordinary users.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  void _refresh(WidgetRef ref) {
    ref.invalidate(adminOverviewProvider);
    ref.invalidate(adminReportsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminOverviewProvider);
    final scheme = context.colors;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh dashboard',
            icon: const Icon(Icons.refresh),
            onPressed: () => _refresh(ref),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _refresh(ref),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: async.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxxl),
              child: AppLoading(),
            ),
            error: (error, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxxl),
              child: AppErrorState(onRetry: () => _refresh(ref)),
            ),
            data: (overview) => AppContent(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(reports: overview.reports),
                  const SizedBox(height: AppSpacing.xl),
                  _StatGrid(overview: overview),
                  const SizedBox(height: AppSpacing.xl),
                  _QuickActions(reports: overview.reports),
                  const SizedBox(height: AppSpacing.xl),
                  _BreakdownSection(
                    title: 'Listings by city',
                    subtitle: 'Where the marketplace has the most supply',
                    icon: Icons.location_city_outlined,
                    rows: overview.propertiesByCity,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _BreakdownSection(
                    title: 'Listing mix',
                    subtitle: 'Rent, buy and commercial inventory',
                    icon: Icons.domain_outlined,
                    rows: overview.propertiesByType,
                    color: scheme.tertiary,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _BreakdownSection(
                    title: 'Rental requests',
                    subtitle: 'Current pipeline health',
                    icon: Icons.handshake_outlined,
                    rows: overview.requestStatus,
                    color: context.palette.success,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _RecentReports(refresh: () => _refresh(ref)),
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.reports});

  final int reports;

  @override
  Widget build(BuildContext context) {
    final text = context.texts;
    final scheme = context.colors;
    final compact = MediaQuery.sizeOf(context).width < AppBreakpoints.compact;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Marketplace at a glance',
                style: (compact ? text.headlineSmall : text.headlineMedium)
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Live counts and moderation work in one place.',
                style: text.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        AppStatusChip(
          label: reports == 0 ? 'ALL CLEAR' : '$reports TO REVIEW',
          tone: reports == 0 ? AppStatusTone.approved : AppStatusTone.pending,
          icon: reports == 0 ? Icons.verified : Icons.flag,
        ),
      ],
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.overview});

  final AdminOverview overview;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scheme = context.colors;
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= AppBreakpoints.expanded
        ? 4
        : (width >= AppBreakpoints.compact ? 2 : 1);

    final stats = <_StatCard>[
      _StatCard(
        icon: Icons.apartment_outlined,
        label: 'Listings',
        value: overview.properties.toString(),
        detail:
            '${overview.availableProperties} available · '
            '${overview.unavailableProperties} hidden',
        color: scheme.primary,
      ),
      _StatCard(
        icon: Icons.people_outline,
        label: 'Members',
        value: overview.profiles.toString(),
        detail: '${overview.admins} admin${overview.admins == 1 ? '' : 's'}',
        color: scheme.tertiary,
      ),
      _StatCard(
        icon: Icons.flag_outlined,
        label: 'Open reports',
        value: overview.reports.toString(),
        detail: overview.reports == 0 ? 'Queue is clear' : 'Needs review',
        color: overview.reports == 0 ? palette.success : palette.danger,
      ),
      _StatCard(
        icon: Icons.pending_actions_outlined,
        label: 'Pending requests',
        value: overview.pendingRequests.toString(),
        detail: '${overview.maintenanceRequests} maintenance issues',
        color: palette.warning,
      ),
    ];

    return GridView.count(
      crossAxisCount: columns,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      childAspectRatio: columns == 1 ? 2.6 : 1.75,
      children: stats,
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = context.texts;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: AppRadius.rMd,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label.toUpperCase(),
                  style: text.labelSmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  value,
                  style: text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  detail,
                  style: text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.reports});

  final int reports;

  @override
  Widget build(BuildContext context) {
    final text = context.texts;
    final scheme = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(title: 'Quick actions'),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            _ActionTile(
              icon: Icons.flag,
              label: 'Review reports',
              subtitle: reports == 0 ? 'Nothing waiting' : '$reports waiting',
              color: reports == 0 ? scheme.primary : context.palette.danger,
              onTap: () => context.go('/admin/reports'),
            ),
            _ActionTile(
              icon: Icons.list_alt,
              label: 'Browse listings',
              subtitle: 'See what is live',
              color: scheme.tertiary,
              onTap: () => context.go('/properties?type=rent'),
            ),
            _ActionTile(
              icon: Icons.dashboard_outlined,
              label: 'Owner tools',
              subtitle: 'Requests and listings',
              color: scheme.primary,
              onTap: () => context.go('/owner'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Moderation is enforced server-side — a user cannot grant themselves '
          'admin access from the profile screen.',
          style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = context.texts;
    final width = MediaQuery.sizeOf(context).width;
    final tileWidth = width >= AppBreakpoints.compact
        ? 240.0
        : width - (2 * AppSpacing.lg);

    return SizedBox(
      width: tileWidth,
      child: AppSurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              foregroundColor: color,
              child: Icon(icon, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: text.bodySmall?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class _BreakdownSection extends StatelessWidget {
  const _BreakdownSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.rows,
    required this.color,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<AdminBreakdown> rows;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = context.texts;
    final max = rows.fold<int>(
      0,
      (prev, row) => row.value > prev ? row.value : prev,
    );

    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: text.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (rows.isEmpty)
            Text(
              'No data yet.',
              style: text.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            )
          else
            Column(
              children: [
                for (final row in rows) ...[
                  Row(
                    children: [
                      SizedBox(
                        width: 110,
                        child: Text(
                          row.label,
                          style: text.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: AppRadius.rPill,
                          child: LinearProgressIndicator(
                            value: max == 0 ? 0 : row.value / max,
                            minHeight: 8,
                            backgroundColor: color.withValues(alpha: 0.12),
                            color: color,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${row.value}',
                          textAlign: TextAlign.end,
                          style: text.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _RecentReports extends ConsumerWidget {
  const _RecentReports({required this.refresh});

  final VoidCallback refresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminReportsProvider);
    final text = context.texts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionHeader(
          title: 'Recent reports',
          subtitle: 'Newest first',
          trailing: TextButton.icon(
            onPressed: () => context.go('/admin/reports'),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Open queue'),
          ),
        ),
        async.when(
          loading: () => const AppLoading(),
          error: (error, _) => AppErrorState(onRetry: refresh),
          data: (reports) {
            if (reports.isEmpty) {
              return AppSurfaceCard(
                child: Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      color: context.palette.success,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'No reports to review. The marketplace is clean.',
                        style: text.bodyMedium,
                      ),
                    ),
                  ],
                ),
              );
            }
            return Column(
              children: [
                for (final report in reports.take(3))
                  AppSurfaceCard(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    onTap: () => context.go('/admin/reports'),
                    child: Row(
                      children: [
                        Icon(
                          Icons.flag_outlined,
                          color: context.palette.danger,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                report.propertyTitle,
                                style: text.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                report.reason,
                                style: text.bodySmall?.copyWith(
                                  color: context.colors.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
