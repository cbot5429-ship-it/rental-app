import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../providers/service_providers.dart';
import '../services/auth_session.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_back_button.dart';
import '../widgets/common/app_components.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String conversationId;
  final String otherName;
  const ChatScreen({
    super.key,
    required this.conversationId,
    required this.otherName,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  late final StreamSubscription<List<Map<String, dynamic>>> _subscription;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _subscription = ref
        .read(messageServiceProvider)
        .messages(widget.conversationId)
        .listen(
          _sortMessages,
          onError: (Object error) {
            if (!mounted) return;
            showErrorSnack(context, 'Lost connection to chat');
          },
        );
  }

  /// The realtime stream does not guarantee ordering, so sort explicitly.
  void _sortMessages(List<Map<String, dynamic>> rows) {
    final sorted = List<Map<String, dynamic>>.from(rows)
      ..sort((a, b) {
        final timeA = DateTime.parse(a['created_at']);
        final timeB = DateTime.parse(b['created_at']);
        return timeA.compareTo(timeB);
      });

    setState(() => _messages = sorted);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: AppDurations.normal,
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;

    _ctrl.clear();
    setState(() => _sending = true);
    try {
      await ref.read(messageServiceProvider).send(widget.conversationId, text);
    } catch (error) {
      if (!mounted) return;
      _ctrl.text = text;
      showErrorSnack(context, 'Message not sent');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    _subscription.cancel();
    super.dispose();
  }

  String _dateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(date.year, date.month, date.day);
    final diff = today.difference(msgDay).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return DateFormat.EEEE().format(date);
    return DateFormat.yMMMd().format(date);
  }

  bool _isNewDay(int index) {
    if (index == 0) return true;
    final prev = DateTime.parse(_messages[index - 1]['created_at']).toLocal();
    final curr = DateTime.parse(_messages[index]['created_at']).toLocal();
    return prev.day != curr.day ||
        prev.month != curr.month ||
        prev.year != curr.year;
  }

  @override
  Widget build(BuildContext context) {
    final uid = AuthSession.idOrNull();
    final scheme = context.colors;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(to: '/inbox'),
        title: Text(widget.otherName),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? const AppEmptyState(
                    icon: Icons.chat_bubble_outline,
                    title: 'No messages yet',
                    message: 'Say hello to start the conversation.',
                  )
                : AppContent(
                    alignment: Alignment.bottomCenter,
                    child: ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.lg,
                      ),
                      itemCount: _messages.length,
                      itemBuilder: (_, i) {
                        final message = _messages[i];
                        final mine = message['sender_id'] == uid;
                        final time = DateTime.parse(message['created_at'])
                            .toLocal();

                        return Column(
                          children: [
                            if (_isNewDay(i))
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.md,
                                ),
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.md,
                                      vertical: AppSpacing.xs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: scheme.surfaceContainerHigh,
                                      borderRadius: AppRadius.rPill,
                                    ),
                                    child: Text(
                                      _dateLabel(time),
                                      style: context.texts.labelSmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            _MessageBubble(
                              text: message['body']?.toString() ?? '',
                              timeLabel: DateFormat.jm().format(time),
                              mine: mine,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.lg,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        filled: true,
                        fillColor: scheme.surfaceContainerHigh,
                        border: OutlineInputBorder(
                          borderRadius: AppRadius.rPill,
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: AppRadius.rPill,
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: AppRadius.rPill,
                          borderSide: BorderSide(color: scheme.primary),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: scheme.onPrimary,
                            ),
                          )
                        : const Icon(Icons.send, size: 20),
                    tooltip: 'Send',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.text,
    required this.timeLabel,
    required this.mine,
  });

  final String text;
  final String timeLabel;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final textTheme = context.texts;
    final background = mine ? scheme.primary : scheme.surfaceContainerHigh;
    final foreground = mine ? scheme.onPrimary : scheme.onSurface;

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md + 2,
          vertical: AppSpacing.sm + 2,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadius.lg),
            topRight: const Radius.circular(AppRadius.lg),
            bottomLeft: Radius.circular(mine ? AppRadius.lg : AppSpacing.xs),
            bottomRight: Radius.circular(mine ? AppSpacing.xs : AppRadius.lg),
          ),
          boxShadow: AppElevation.card(context.palette.shadow),
        ),
        child: Column(
          crossAxisAlignment: mine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: textTheme.bodyMedium?.copyWith(
                color: foreground,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              timeLabel,
              style: textTheme.labelSmall?.copyWith(
                color: foreground.withValues(alpha: 0.65),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
