import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/compare_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/currency_format.dart';
import '../widgets/common/app_components.dart';

class CompareScreen extends ConsumerWidget {
  final List<Map<String, dynamic>> properties;
  const CompareScreen({super.key, required this.properties});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = context.texts;
    final scheme = context.colors;
    final basket = ref.watch(compareProvider);
    // Prefer the persisted basket when it has loaded; the route `extra` is a
    // fallback for the first frame before SharedPreferences is read.
    final properties = basket.hasValue
        ? basket.value!.map((p) => p.toJson()).toList()
        : this.properties;

    if (properties.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Compare Properties')),
        body: const AppEmptyState(
          icon: Icons.compare_arrows,
          title: 'Nothing to compare',
          message: 'Long-press at least two listings to compare them.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare Properties'),
        actions: [
          IconButton(
            tooltip: 'Clear comparison',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => ref.read(compareProvider.notifier).clear(),
          ),
        ],
      ),
      body: AppContent(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SingleChildScrollView(
            child: DataTable(
              columnSpacing: AppSpacing.xl,
              headingRowColor: WidgetStatePropertyAll(
                scheme.surfaceContainerHigh,
              ),
              columns: [
                DataColumn(
                  label: Text(
                    'Feature',
                    style: text.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ...properties.map(
                  (p) => DataColumn(
                    label: Text(
                      p['title'] ?? '',
                      style: text.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
              rows: [
                DataRow(
                  cells: [
                    const DataCell(Text('Photo')),
                    ...properties.map((p) {
                      final images =
                          (p['images'] as List?)?.cast<String>() ?? [];
                      return DataCell(
                        images.isEmpty
                            ? Icon(
                                Icons.home_outlined,
                                color: scheme.onSurfaceVariant,
                              )
                            : ClipRRect(
                                borderRadius: AppRadius.rSm,
                                child: CachedNetworkImage(
                                  imageUrl: images.first,
                                  width: 110,
                                  height: 80,
                                  fit: BoxFit.cover,
                                ),
                              ),
                      );
                    }),
                  ],
                ),
                DataRow(
                  cells: [
                    const DataCell(Text('Price')),
                    ...properties.map(
                      (p) => DataCell(
                        Text(formatINR(p['price_per_month'] as num)),
                      ),
                    ),
                  ],
                ),
                DataRow(
                  cells: [
                    const DataCell(Text('City')),
                    ...properties.map(
                      (p) => DataCell(Text('${p['city'] ?? ''}')),
                    ),
                  ],
                ),
                DataRow(
                  cells: [
                    const DataCell(Text('Bedrooms')),
                    ...properties.map(
                      (p) => DataCell(Text('${p['bedrooms'] ?? '-'}')),
                    ),
                  ],
                ),
                DataRow(
                  cells: [
                    const DataCell(Text('Bathrooms')),
                    ...properties.map(
                      (p) => DataCell(Text('${p['bathrooms'] ?? '-'}')),
                    ),
                  ],
                ),
                DataRow(
                  cells: [
                    const DataCell(Text('Furnishing')),
                    ...properties.map(
                      (p) => DataCell(Text('${p['furnishing'] ?? 'N/A'}')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
