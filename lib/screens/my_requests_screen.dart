import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/rental_request_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_back_button.dart';
import '../widgets/common/app_components.dart';

class MyRequestsScreen extends ConsumerWidget {
  const MyRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myRequestsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('My Rental Requests'),
      ),
      body: async.when(
        loading: () => const AppLoading(),
        error: (error, _) =>
            AppErrorState(onRetry: () => ref.invalidate(myRequestsProvider)),
        data: (items) {
          if (items.isEmpty) {
            return const AppEmptyState(
              icon: Icons.assignment_outlined,
              title: 'No requests yet',
              message: 'Requests you send to property owners will appear here.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(myRequestsProvider),
            child: AppContent(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, i) {
                  final req = items[i];
                  final status = (req['status'] ?? 'pending').toString();
                  return AppSurfaceCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.xs,
                      ),
                      leading: Icon(
                        Icons.home_work_outlined,
                        color: context.colors.primary,
                      ),
                      title: Text(
                        req['properties']?['title'] ?? 'Property',
                        style: context.texts.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: AppStatusChip.fromStatus(status),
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
