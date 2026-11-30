import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart' show supabase;
import '../models/property.dart';
import '../providers/favorites_providers.dart';
import '../providers/service_providers.dart';
import '../services/auth_session.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/currency_format.dart';
import '../utils/clipboard_copy_stub.dart'
    if (dart.library.html) '../utils/clipboard_copy_web.dart';
import '../widgets/common/app_back_button.dart';
import '../widgets/common/app_components.dart';
import '../widgets/property_card.dart';
import '../widgets/reviews_section.dart';

class PropertyDetailScreen extends ConsumerStatefulWidget {
  final Property property;
  const PropertyDetailScreen({super.key, required this.property});

  @override
  ConsumerState<PropertyDetailScreen> createState() =>
      _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends ConsumerState<PropertyDetailScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isFav = false;
  bool _requestingRent = false;
  bool _openingChat = false;

  @override
  void initState() {
    super.initState();
    _checkFav();
  }

  @override
  void didUpdateWidget(covariant PropertyDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.property.id != widget.property.id) {
      _currentPage = 0;
      _isFav = false;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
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

  Future<void> _shareListing() async {
    final url = 'https://rental-app.app/properties/${widget.property.id}';
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) showSuccessSnack(context, 'Link copied to clipboard');
  }

  Future<void> _showContactDetails() async {
    try {
      final row = await supabase
          .from('profiles')
          .select('full_name, phone')
          .eq('id', widget.property.ownerId)
          .maybeSingle();
      final name = row?['full_name']?.toString().trim();
      final phone = row?['phone']?.toString().trim();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Contact details'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Owner: ${name?.isNotEmpty == true ? name : 'Unknown'}'),
              const SizedBox(height: AppSpacing.sm),
              SelectableText(
                'Phone: ${phone?.isNotEmpty == true ? phone : 'Not available'}',
              ),
              if (phone?.isNotEmpty == true) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Tap and hold the number above to copy, or use the Copy button.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
          actions: [
            if (phone?.isNotEmpty == true)
              TextButton(
                onPressed: () async {
                  var copied = false;
                  try {
                    await Clipboard.setData(ClipboardData(text: phone!));
                    copied = true;
                  } catch (_) {
                    copied = await copyTextToClipboard(phone!);
                  }
                  if (!copied) {
                    copied = await copyTextToClipboard(phone!);
                  }
                  if (context.mounted) {
                    if (copied) {
                      showSuccessSnack(context, 'Phone number copied');
                    } else {
                      showAppSnack(
                        context,
                        'Could not copy; select the number manually',
                      );
                    }
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('Copy'),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) showAppSnack(context, 'Could not load contact details');
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  bool get _isOwner => widget.property.ownerId == supabase.auth.currentUser?.id;

  Future<void> _showMaintenanceDialog() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Report maintenance issue'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Describe the issue...'),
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

    final issue = controller.text.trim();
    controller.dispose();
    if (confirmed != true || issue.isEmpty) return;

    try {
      await ref
          .read(maintenanceServiceProvider)
          .submitRequest(
            propertyId: widget.property.id,
            ownerId: widget.property.ownerId,
            issue: issue,
          );
      if (!mounted) return;
      showSuccessSnack(context, 'Maintenance request sent');
    } catch (error) {
      if (!mounted) return;
      showAppSnack(context, '$error', kind: AppSnackKind.info);
    }
  }

  Future<void> _requestRent() async {
    if (_isOwner) {
      showAppSnack(context, 'You own this property.');
      return;
    }
    setState(() => _requestingRent = true);

    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Send request'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Message to owner...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );

    final message = controller.text.trim();
    controller.dispose();
    if (confirmed != true) {
      if (mounted) setState(() => _requestingRent = false);
      return;
    }

    try {
      await ref
          .read(rentalRequestServiceProvider)
          .submitRequest(
            propertyId: widget.property.id,
            ownerId: widget.property.ownerId,
            message: message,
          );
      if (!mounted) return;
      showSuccessSnack(context, 'Request sent');
    } catch (error) {
      if (!mounted) return;
      showErrorSnack(context, 'Could not send request');
    } finally {
      if (mounted) setState(() => _requestingRent = false);
    }
  }

  Future<void> _messageOwner() async {
    if (_isOwner) {
      showAppSnack(context, 'You own this property.');
      return;
    }
    setState(() => _openingChat = true);
    try {
      final conversationId = await ref
          .read(messageServiceProvider)
          .getOrCreateConversation(
            propertyId: widget.property.id,
            ownerId: widget.property.ownerId,
          );
      if (!mounted) return;
      context.go('/chat/$conversationId', extra: {'otherName': 'Owner'});
    } catch (error) {
      if (!mounted) return;
      showErrorSnack(context, 'Could not open chat');
    } finally {
      if (mounted) setState(() => _openingChat = false);
    }
  }

  Future<void> _reportListing() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Report listing'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Why are you reporting this?',
          ),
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

    final reason = controller.text.trim();
    controller.dispose();
    if (confirmed != true || reason.isEmpty) return;

    try {
      await supabase.from('reports').insert({
        'property_id': widget.property.id,
        'reporter_id': AuthSession.requireId(),
        'reason': reason,
      });
      if (!mounted) return;
      showSuccessSnack(context, 'Report submitted');
    } catch (error) {
      if (!mounted) return;
      showErrorSnack(context, 'Could not submit report');
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.texts;
    final images = widget.property.images;
    final listingType = widget.property.listingType;
    final priceLabel = listingType == 'buy' ? 'Price' : 'Rent / month';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: MediaQuery.of(context).size.width * 10 / 16,
            pinned: true,
            backgroundColor: scheme.surface,
            surfaceTintColor: Colors.transparent,
            leading: const AppBackButton(),
            actions: [
              IconButton(
                icon: Icon(
                  _isFav ? Icons.favorite : Icons.favorite_border,
                  color: _isFav ? context.palette.danger : scheme.onSurface,
                ),
                tooltip: _isFav ? 'Remove from favorites' : 'Add to favorites',
                onPressed: _toggleFav,
              ),
              IconButton(
                icon: const Icon(Icons.share_outlined),
                tooltip: 'Share listing',
                onPressed: _shareListing,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: images.isEmpty
                  ? Container(
                      color: scheme.surfaceContainerHigh,
                      child: Icon(
                        Icons.home_work_outlined,
                        size: 64,
                        color: scheme.onSurfaceVariant,
                      ),
                    )
                  : ClipRRect(
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(AppRadius.xxl),
                        bottomRight: Radius.circular(AppRadius.xxl),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          PageView.builder(
                            controller: _pageController,
                            itemCount: images.length,
                            onPageChanged: (index) =>
                                setState(() => _currentPage = index),
                            itemBuilder: (_, i) => CachedNetworkImage(
                              imageUrl: images[i],
                              fit: BoxFit.cover,
                              memCacheWidth: 1200,
                              placeholder: (_, _) =>
                                  Container(color: scheme.surfaceContainerHigh),
                              errorWidget: (_, _, _) => Container(
                                color: scheme.surfaceContainerHigh,
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                          if (images.length > 1 && _currentPage > 0)
                            _GalleryArrow(
                              alignment: Alignment.centerLeft,
                              icon: Icons.arrow_back_ios_new,
                              onTap: () => _pageController.previousPage(
                                duration: AppDurations.normal,
                                curve: Curves.easeInOut,
                              ),
                            ),
                          if (images.length > 1 &&
                              _currentPage < images.length - 1)
                            _GalleryArrow(
                              alignment: Alignment.centerRight,
                              icon: Icons.arrow_forward_ios,
                              onTap: () => _pageController.nextPage(
                                duration: AppDurations.normal,
                                curve: Curves.easeInOut,
                              ),
                            ),
                          if (images.length > 1)
                            Positioned(
                              bottom: AppSpacing.lg,
                              left: 0,
                              right: 0,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(images.length, (index) {
                                  final active = _currentPage == index;
                                  return AnimatedContainer(
                                    duration: AppDurations.fast,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.xxs,
                                    ),
                                    width: active ? 10 : 7,
                                    height: active ? 10 : 7,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withValues(
                                        alpha: active ? 0.95 : 0.5,
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ),
          if (images.isNotEmpty && images.length > 1)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.sm,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => context.go(
                      '/properties/${widget.property.id}/gallery',
                      extra: {
                        'images': images,
                        'index': _currentPage,
                        'property': widget.property.toJson(),
                      },
                    ),
                    icon: const Icon(Icons.fullscreen, size: 18),
                    label: Text('View all ${images.length} photos'),
                  ),
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: AppContent(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            widget.property.title,
                            style: text.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        AppStatusChip(
                          label: listingType.toString().toUpperCase(),
                          tone: AppStatusTone.info,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            [widget.property.city, widget.property.pincode]
                                .whereType<String>()
                                .where((s) => s.isNotEmpty)
                                .join(' – '),
                            style: text.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final query = Uri.encodeComponent(
                          '${widget.property.city} ${widget.property.pincode}',
                        );
                        final uri = Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=$query',
                        );
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      },
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('View on Map'),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      formatINR(widget.property.pricePerMonth),
                      style: text.headlineMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      priceLabel,
                      style: text.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppSurfaceCard(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _FeatureItem(
                            icon: Icons.bed_outlined,
                            value: '${widget.property.bedrooms}',
                            label: 'Beds',
                          ),
                          _VerticalDivider(color: scheme.outlineVariant),
                          _FeatureItem(
                            icon: Icons.bathtub_outlined,
                            value: '${widget.property.bathrooms}',
                            label: 'Baths',
                          ),
                          _VerticalDivider(color: scheme.outlineVariant),
                          _FeatureItem(
                            icon: Icons.apartment_outlined,
                            value: widget.property.propertyType ?? 'N/A',
                            label: 'Type',
                          ),
                          _VerticalDivider(color: scheme.outlineVariant),
                          _FeatureItem(
                            icon: Icons.chair_outlined,
                            value: widget.property.furnishing ?? 'N/A',
                            label: 'Furnish',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const AppSectionHeader(title: 'Description'),
                    Text(
                      widget.property.description ?? 'No description provided.',
                      style: text.bodyMedium?.copyWith(height: 1.55),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    if (listingType != 'buy') ...[
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                          onPressed: _requestingRent ? null : _requestRent,
                          icon: _requestingRent
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.assignment_turned_in),
                          label: Text(
                            _requestingRent ? 'Sending...' : 'Request to Rent',
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.tonalIcon(
                        onPressed: _openingChat ? null : _messageOwner,
                        icon: _openingChat
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.chat_bubble_outline),
                        label: Text(
                          _openingChat ? 'Opening...' : 'Message Owner',
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: _showContactDetails,
                        icon: const Icon(Icons.contact_phone_outlined),
                        label: const Text('Contact Details'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        if (widget.property.listingType == 'rent') ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.build_outlined, size: 18),
                              label: const Text('Maintenance'),
                              onPressed: _showMaintenanceDialog,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                        ],
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: Icon(
                              Icons.flag_outlined,
                              size: 18,
                              color: context.palette.danger,
                            ),
                            label: Text(
                              'Report',
                              style: TextStyle(color: context.palette.danger),
                            ),
                            onPressed: _reportListing,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    Divider(color: scheme.outlineVariant),
                    const SizedBox(height: AppSpacing.lg),
                    ReviewsSection(propertyId: widget.property.id),
                    const SizedBox(height: AppSpacing.xxl),
                    const AppSectionHeader(title: 'Similar Properties'),
                    const SizedBox(height: AppSpacing.sm),
                    _SimilarProperties(
                      city: widget.property.city,
                      listingType: widget.property.listingType,
                      excludeId: widget.property.id,
                    ),
                    const SizedBox(height: AppSpacing.xxxl),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryArrow extends StatelessWidget {
  const _GalleryArrow({
    required this.alignment,
    required this.icon,
    required this.onTap,
  });

  final Alignment alignment;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Material(
          color: Colors.black.withValues(alpha: 0.35),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: IconButton(
            tooltip: icon == Icons.arrow_back_ios_new
                ? 'Previous photo'
                : 'Next photo',
            onPressed: onTap,
            icon: Icon(icon, color: Colors.white, size: 18),
          ),
        ),
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.texts;

    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 24, color: scheme.primary),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          Text(
            label,
            style: text.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      color: color,
    );
  }
}

class _SimilarProperties extends StatelessWidget {
  const _SimilarProperties({
    required this.city,
    required this.listingType,
    required this.excludeId,
  });

  final String city;
  final String listingType;
  final String excludeId;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: supabase
          .from('properties')
          .select()
          .eq('city', city)
          .eq('listing_type', listingType)
          .neq('id', excludeId)
          .limit(5),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final items = snapshot.data ?? [];
        if (items.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: Text(
              'No similar properties found.',
              style: context.texts.bodySmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          );
        }
        return SizedBox(
          height: 280,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            itemBuilder: (context, i) {
              final prop = Property.fromJson(items[i]);
              return Container(
                width: 220,
                margin: const EdgeInsets.only(right: AppSpacing.md),
                child: PropertyCard(
                  property: prop,
                  onTap: () => context.go(
                    '/properties/${prop.id}',
                    extra: prop.toJson(),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
