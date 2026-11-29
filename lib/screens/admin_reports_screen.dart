import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../providers/admin_reports_providers.dart';
import '../providers/service_providers.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_components.dart';

class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  void _refresh(WidgetRef ref) {
    ref.invalidate(adminReportsProvider);
    ref.invalidate(adminOverviewProvider);
  }

  Future<void> _dismiss(WidgetRef ref, AdminReport report) async {
    final context = ref.context;
    try {
      final removed = await ref
          .read(adminServiceProvider)
          .dismissReport(report.id);
      if (!context.mounted) return;
      if (!removed) {
        showErrorSnack(context, 'That report is no longer available');
      } else {
        showSuccessSnack(context, 'Report dismissed');
      }
      _refresh(ref);
    } catch (_) {
      if (context.mounted) {
        showErrorSnack(context, 'Could not dismiss the report');
      }
    }
  }

  Future<void> _deleteListing(WidgetRef ref, AdminReport report) async {
    final context = ref.context;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Listing?'),
        content: Text(
          '“${report.propertyTitle}” and its report will be permanently '
          'removed. Existing conversations and requests for this listing '
          'will be removed too.',
        ),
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

    try {
      final removed = await ref
          .read(adminServiceProvider)
          .deleteListingForReport(report.id);
      if (!context.mounted) return;
      if (!removed) {
        showErrorSnack(context, 'That report is no longer available');
      } else {
        showSuccessSnack(context, 'Listing deleted');
      }
      _refresh(ref);
    } catch (_) {
      if (context.mounted) {
        showErrorSnack(context, 'Could not delete the listing');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminReportsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Queue'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin'),
          tooltip: 'Back to admin overview',
        ),
      ),
      body: async.when(
        loading: () => const AppLoading(),
        error: (error, _) =>
            AppErrorState(onRetry: () => ref.invalidate(adminReportsProvider)),
        data: (reports) {
          if (reports.isEmpty) {
            return const AppEmptyState(
              icon: Icons.verified_outlined,
              title: 'No active reports',
              message: 'Nothing has been reported. The marketplace is clean.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(adminReportsProvider),
            child: AppContent(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ListView.separated(
                itemCount: reports.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, i) {
                  final report = reports[i];
                  return _ReportTile(
                    report: report,
                    onDismiss: () => _dismiss(ref, report),
                    onDelete: () => _deleteListing(ref, report),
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

class _ReportTile extends StatelessWidget {
  const _ReportTile({
    required this.report,
    required this.onDismiss,
    required this.onDelete,
  });

  final AdminReport report;
  final VoidCallback onDismiss;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.texts;
    final reportedAt = report.createdAt?.toLocal();
    final when = reportedAt == null
        ? null
        : DateFormat.MMMd().add_jm().format(reportedAt);

    return AppSurfaceCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.propertyTitle,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Reported by ${report.reporterName}'
                  '${when == null ? '' : ' · $when'}',
                  style: text.bodySmall?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '“${report.reason}”',
                  style: text.bodySmall?.copyWith(
                    color: palette.danger,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.check_circle_outline, color: palette.success),
            tooltip: 'Dismiss report',
            onPressed: onDismiss,
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: palette.danger),
            tooltip: 'Delete listing',
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
