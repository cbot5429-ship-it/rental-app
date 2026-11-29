import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/property.dart';
import '../providers/compare_providers.dart';
import '../providers/favorites_providers.dart';
import '../providers/service_providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/currency_format.dart';

class PropertyCard extends ConsumerStatefulWidget {
  final Property property;
  final VoidCallback? onTap;
  const PropertyCard({super.key, required this.property, this.onTap});

  @override
  ConsumerState<PropertyCard> createState() => _PropertyCardState();
}

class _PropertyCardState extends ConsumerState<PropertyCard> {
  bool _isFav = false;
  bool _hovering = false;
  int _hoverIndex = 0;
  Timer? _hoverTimer;

  @override
  void initState() {
    super.initState();
    _checkFav();
  }

  @override
  void didUpdateWidget(covariant PropertyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.property.id != widget.property.id) {
      _isFav = false;
      _checkFav();
    }
  }

  Future<void> _checkFav() async {
    final fav = await ref
        .read(favoriteServiceProvider)
        .isFavorite(widget.property.id);
    if (mounted) setState(() => _isFav = fav);
  }

  Future<void> _toggleFav() async {
    unawaited(HapticFeedback.lightImpact());
    setState(() => _isFav = !_isFav);
    try {
      await ref.read(favoriteServiceProvider).toggle(widget.property.id);
      ref.invalidate(favoritesProvider);
    } catch (_) {
      if (mounted) setState(() => _isFav = !_isFav);
    }
  }

  @override
  void dispose() {
    _hoverTimer?.cancel();
    super.dispose();
  }

  void _startHoverCycle() {
    if (_hovering || widget.property.images.length < 2) return;
    _hovering = true;
    _hoverIndex = 0;
    _hoverTimer?.cancel();
    _hoverTimer = Timer.periodic(const Duration(milliseconds: 2000), (_) {
      if (!mounted) return;
      setState(() {
        _hoverIndex = (_hoverIndex + 1) % widget.property.images.length;
      });
    });
    setState(() {});
  }

  void _stopHoverCycle() {
    if (!_hovering) return;
    _hoverTimer?.cancel();
    _hoverTimer = null;
    _hovering = false;
    _hoverIndex = 0;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = context.palette;
    final property = widget.property;
    final images = property.images;
    final compareList = ref.watch(compareProvider).value ?? const <Property>[];
    final isCompare = compareList.any((p) => p.id == property.id);
    final displayIndex = _hovering && images.isNotEmpty
        ? _hoverIndex % images.length
        : 0;
    final imageUrl = images.isNotEmpty ? images[displayIndex] : null;
    final isRent = property.listingType == 'rent';

    return MouseRegion(
      onEnter: (_) => _startHoverCycle(),
      onExit: (_) => _stopHoverCycle(),
      child: Semantics(
        label:
            '${property.title}, '
            '${formatINR(property.pricePerMonth, withSymbol: false)} rupees, '
            '${property.bedrooms} bedrooms, ${property.bathrooms} bathrooms',
        button: true,
        child: Container(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: AppRadius.rXl,
            boxShadow: AppElevation.card(palette.shadow),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    AspectRatio(
                      aspectRatio: 16 / 10,
                      child: imageUrl != null
                          ? CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                              memCacheWidth: 800,
                              placeholder: (_, _) =>
                                  Container(color: scheme.surfaceContainerHigh),
                              errorWidget: (_, _, _) => Container(
                                color: scheme.surfaceContainerHigh,
                                child: Icon(
                                  Icons.home,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            )
                          : Container(
                              color: scheme.surfaceContainerHigh,
                              child: Icon(
                                Icons.home,
                                size: 48,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                    ),
                    Positioned(
                      top: AppSpacing.md,
                      left: AppSpacing.md,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  (isRent
                                          ? palette.badgeRent
                                          : palette.badgeSale)
                                      .withValues(alpha: 0.92),
                              borderRadius: AppRadius.rSm,
                            ),
                            child: Text(
                              isRent ? 'FOR RENT' : 'FOR SALE',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          if (property.isFeatured) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: palette.warning.withValues(alpha: 0.92),
                                borderRadius: AppRadius.rSm,
                              ),
                              child: const Text(
                                'FEATURED',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (property.isAvailable == false)
                      Positioned(
                        bottom: AppSpacing.xs,
                        left: AppSpacing.xs,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: palette.danger.withValues(alpha: 0.92),
                            borderRadius: AppRadius.rSm,
                          ),
                          child: const Text(
                            'UNAVAILABLE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    if (images.length > 1)
                      Positioned(
                        bottom: AppSpacing.xs,
                        right: AppSpacing.xs,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: AppRadius.rSm,
                          ),
                          child: Text(
                            '${images.length} 📷',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: AppSpacing.sm,
                      right: AppSpacing.sm,
                      child: Semantics(
                        label: _isFav
                            ? 'Remove from favorites'
                            : 'Add to favorites',
                        button: true,
                        child: Container(
                          decoration: BoxDecoration(
                            color: scheme.surface.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: Icon(
                              _isFav ? Icons.favorite : Icons.favorite_border,
                              color: _isFav
                                  ? palette.danger
                                  : scheme.onSurfaceVariant,
                            ),
                            onPressed: _toggleFav,
                            tooltip: _isFav
                                ? 'Remove from favorites'
                                : 'Add to favorites',
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: AppSpacing.sm + 48,
                      right: AppSpacing.sm,
                      child: Semantics(
                        label: isCompare
                            ? 'Remove from compare'
                            : 'Add to compare',
                        button: true,
                        child: Container(
                          decoration: BoxDecoration(
                            color: scheme.surface.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: Icon(
                              isCompare
                                  ? Icons.check_box
                                  : Icons.check_box_outline_blank,
                              color: isCompare
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                            onPressed: () async {
                              final result = await ref
                                  .read(compareProvider.notifier)
                                  .toggle(property);
                              if (result == null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'You can compare up to 3 properties.',
                                    ),
                                  ),
                                );
                              }
                            },
                            tooltip: isCompare
                                ? 'Remove from compare'
                                : 'Add to compare',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              property.title,
                              style: Theme.of(context).textTheme.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            formatINR(property.pricePerMonth),
                            style: TextStyle(
                              color: scheme.primary,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              '${property.city} - ${property.pincode}',
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Divider(height: 1, color: scheme.outlineVariant),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          _featureIcon(
                            context,
                            Icons.bed,
                            '${property.bedrooms} Beds',
                          ),
                          _featureIcon(
                            context,
                            Icons.bathtub,
                            '${property.bathrooms} Baths',
                          ),
                          if (property.propertyType != null &&
                              property.propertyType!.isNotEmpty)
                            Text(
                              property.propertyType!,
                              style: Theme.of(context).textTheme.labelSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _featureIcon(BuildContext context, IconData icon, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: scheme.onSurfaceVariant),
        const SizedBox(width: 2),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
