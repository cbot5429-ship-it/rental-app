import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/property_filter.dart';
import '../theme/app_spacing.dart';

Future<PropertyFilter?> showFilterSheet(
  BuildContext context,
  PropertyFilter current,
) {
  return showModalBottomSheet<PropertyFilter>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(borderRadius: AppRadius.sheet),
    builder: (_) => _FilterSheet(initial: current),
  );
}

class _FilterSheet extends StatefulWidget {
  final PropertyFilter initial;
  const _FilterSheet({required this.initial});
  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final PropertyFilter f;
  late final TextEditingController cityCtrl;
  late RangeValues priceRange;
  int bedrooms = 0;
  String? type;
  String? furnishing;

  final _inr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    f = widget.initial;
    cityCtrl = TextEditingController(text: f.city ?? '');
    priceRange = RangeValues(f.minPrice ?? 0, f.maxPrice ?? 500000);
    bedrooms = f.minBedrooms ?? 0;
    type = f.propertyType;
    furnishing = f.furnishing;
  }

  @override
  void dispose() {
    cityCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: AppRadius.rPill,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Text('Filters', style: text.headlineSmall),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(context, PropertyFilter()),
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: cityCtrl,
              decoration: const InputDecoration(
                labelText: 'City',
                prefixIcon: Icon(Icons.location_city),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Price range', style: text.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _inr.format(priceRange.start.round()),
                  style: text.bodySmall,
                ),
                Text(
                  _inr.format(priceRange.end.round()),
                  style: text.bodySmall,
                ),
              ],
            ),
            RangeSlider(
              values: priceRange,
              min: 0,
              max: 500000,
              divisions: 100,
              labels: RangeLabels(
                _inr.format(priceRange.start.round()),
                _inr.format(priceRange.end.round()),
              ),
              onChanged: (v) => setState(() => priceRange = v),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<int>(
              initialValue: bedrooms == 0 ? null : bedrooms,
              decoration: const InputDecoration(labelText: 'Min Bedrooms'),
              items: [1, 2, 3, 4, 5]
                  .map((n) => DropdownMenuItem(value: n, child: Text('$n+')))
                  .toList(),
              onChanged: (v) => setState(() => bedrooms = v ?? 0),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: type,
              decoration: const InputDecoration(labelText: 'Property Type'),
              items: const [
                DropdownMenuItem(value: 'Apartment', child: Text('Apartment')),
                DropdownMenuItem(
                  value: 'Gated Society',
                  child: Text('Gated Society'),
                ),
                DropdownMenuItem(
                  value: 'Gated Community Villa',
                  child: Text('Gated Community Villa'),
                ),
                DropdownMenuItem(
                  value: 'Independent House/Villa',
                  child: Text('Independent House/Villa'),
                ),
              ],
              onChanged: (v) => setState(() => type = v),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: furnishing,
              decoration: const InputDecoration(labelText: 'Furnishing'),
              items: const [
                DropdownMenuItem(value: 'Furnished', child: Text('Furnished')),
                DropdownMenuItem(
                  value: 'Semi-Furnished',
                  child: Text('Semi-Furnished'),
                ),
                DropdownMenuItem(
                  value: 'Unfurnished',
                  child: Text('Unfurnished'),
                ),
              ],
              onChanged: (v) => setState(() => furnishing = v),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: () {
                  final out = PropertyFilter()
                    ..listingType = f.listingType
                    ..searchQuery = f.searchQuery
                    ..city = cityCtrl.text
                    ..minPrice = priceRange.start > 0 ? priceRange.start : null
                    ..maxPrice = priceRange.end < 500000 ? priceRange.end : null
                    ..minBedrooms = bedrooms > 0 ? bedrooms : null
                    ..propertyType = type
                    ..furnishing = furnishing;
                  Navigator.pop(context, out);
                },
                child: const Text('Apply Filters'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}
