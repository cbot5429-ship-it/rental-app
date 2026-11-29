import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/service_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class ReviewsSection extends ConsumerStatefulWidget {
  final String propertyId;
  const ReviewsSection({super.key, required this.propertyId});

  @override
  ConsumerState<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends ConsumerState<ReviewsSection> {
  late Future<List<Map<String, dynamic>>> _future;
  Map<String, dynamic>? _summary;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant ReviewsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.propertyId != widget.propertyId) {
      _summary = null;
      _reload();
    }
  }

  void _reload() {
    _future = ref.read(reviewServiceProvider).fetch(widget.propertyId);
    ref.read(reviewServiceProvider).summary(widget.propertyId).then((s) {
      if (mounted) setState(() => _summary = s);
    });
  }

  Future<void> _openWriteDialog() async {
    int rating = 5;
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Write a Review'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RatingBar.builder(
              initialRating: 5,
              minRating: 1,
              itemBuilder: (_, _) =>
                  Icon(Icons.star, color: context.palette.star),
              onRatingUpdate: (v) => rating = v.toInt(),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Comment'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref
          .read(reviewServiceProvider)
          .submit(
            propertyId: widget.propertyId,
            rating: rating,
            comment: ctrl.text.trim(),
          );
      _reload();
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Reviews', style: text.titleLarge),
            const SizedBox(width: AppSpacing.sm),
            if (_summary != null && (_summary!['review_count'] ?? 0) > 0)
              Row(
                children: [
                  Icon(Icons.star, size: 18, color: context.palette.star),
                  Text(
                    ' ${_summary!['avg_rating']} (${_summary!['review_count']})',
                    style: text.titleSmall,
                  ),
                ],
              ),
            const Spacer(),
            TextButton.icon(
              onPressed: _openWriteDialog,
              icon: const Icon(Icons.rate_review, size: 18),
              label: const Text('Write'),
            ),
          ],
        ),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            if (snap.hasError) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Text(
                  'Could not load reviews.',
                  style: text.bodySmall?.copyWith(
                    color: context.palette.danger,
                  ),
                ),
              );
            }
            final rows = snap.data ?? [];
            if (rows.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: Text('No reviews yet.', style: text.bodySmall),
              );
            }

            return Column(
              children: rows.map((r) {
                final raw = r['profiles']?['full_name'];
                final name = (raw is String && raw.trim().isNotEmpty)
                    ? raw.trim()
                    : 'Anonymous';
                final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: scheme.primary.withValues(alpha: 0.12),
                    child: Text(
                      initial,
                      style: TextStyle(
                        color: scheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(name, style: text.titleSmall),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RatingBarIndicator(
                        rating: (r['rating'] as num).toDouble(),
                        itemSize: 14,
                        itemBuilder: (_, __) =>
                            Icon(Icons.star, color: context.palette.star),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      if ((r['comment'] ?? '').toString().isNotEmpty)
                        Text(r['comment'], style: text.bodySmall),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
