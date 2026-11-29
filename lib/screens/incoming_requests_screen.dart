import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/rental_request_providers.dart';
import '../providers/service_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_back_button.dart';
import '../widgets/common/app_components.dart';

class IncomingRequestsScreen extends ConsumerWidget {
  const IncomingRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(incomingRequestsProvider);

    Future<void> update(String id, String status) async {
      await ref.read(rentalRequestServiceProvider).updateStatus(id, status);
      if (!context.mounted) return;
      showSuccessSnack(
        context,
        status == 'approved' ? 'Request approved' : 'Request rejected',
      );
      ref.invalidate(incomingRequestsProvider);
    }

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(to: '/owner'),
        title: const Text('Incoming Requests'),
      ),
      body: async.when(
        loading: () => const AppLoading(),
        error: (error, _) => AppErrorState(
          onRetry: () => ref.invalidate(incomingRequestsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const AppEmptyState(
              icon: Icons.mark_email_unread_outlined,
              title: 'No incoming requests',
              message:
                  'When someone asks to rent one of your listings, '
                  'you will see it here.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(incomingRequestsProvider),
            child: AppContent(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, i) {
                  final req = items[i];
                  final status = (req['status'] ?? 'pending').toString();
                  final clientName = req['profiles']?['full_name'] ?? 'Client';
                  final isPending = status == 'pending';
                  final text = context.texts;

                  return AppSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AppAvatar(name: clientName, radius: 18),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    clientName,
                                    style: text.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    req['properties']?['title'] ?? 'Property',
                                    style: text.bodySmall?.copyWith(
                                      color: context.colors.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            AppStatusChip.fromStatus(status),
                          ],
                        ),
                        if ((req['message'] ?? '')
                            .toString()
                            .trim()
                            .isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            '"${req['message']}"',
                            style: text.bodySmall?.copyWith(
                              fontStyle: FontStyle.italic,
                              height: 1.4,
                            ),
                          ),
                        ],
                        if (isPending) ...[
                          const SizedBox(height: AppSpacing.lg),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed: () => update(req['id'], 'rejected'),
                                child: const Text('Reject'),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              FilledButton(
                                onPressed: () => update(req['id'], 'approved'),
                                child: const Text('Approve'),
                              ),
                            ],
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
      ),
    );
  }
}
