import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../main.dart' show supabase;
import '../providers/inbox_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_back_button.dart';
import '../widgets/common/app_components.dart';

class InboxScreen extends ConsumerWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(inboxProvider);
    final uid = supabase.auth.currentUser?.id;
    final scheme = context.colors;
    final text = context.texts;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Inbox'),
      ),
      body: async.when(
        loading: () => const AppLoading(),
        error: (error, _) =>
            AppErrorState(onRetry: () => ref.invalidate(inboxProvider)),
        data: (items) {
          if (items.isEmpty) {
            return const AppEmptyState(
              icon: Icons.chat_bubble_outline,
              title: 'No messages yet',
              message:
                  'Start a conversation from any listing and it will '
                  'appear here.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(inboxProvider),
            child: AppContent(
              child: ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    Divider(height: 1, color: scheme.outlineVariant),
                itemBuilder: (context, i) {
                  final conversation = items[i];
                  final isClient = conversation['client_id'] == uid;
                  final otherName = isClient
                      ? (conversation['owner']?['full_name'] ?? 'Owner')
                      : (conversation['client']?['full_name'] ?? 'Client');
                  final propertyTitle =
                      conversation['properties']?['title'] ?? 'Property';
                  final time = DateTime.parse(conversation['created_at'])
                      .toLocal();
                  final timeString = DateFormat.MMMd().add_jm().format(time);

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    leading: AppAvatar(name: otherName, radius: 24),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            otherName,
                            style: text.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          timeString,
                          style: text.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Text(
                        'Regarding: $propertyTitle',
                        style: text.bodySmall?.copyWith(color: scheme.primary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: scheme.onSurfaceVariant,
                    ),
                    onTap: () => context.go(
                      '/chat/${conversation['id']}',
                      extra: {'otherName': otherName},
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
