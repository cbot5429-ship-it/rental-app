import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/common/app_components.dart';

/// Public first impression of the app.
///
/// The landing page introduces the product and lets people choose an intent
/// before any listings are fetched or shown. It deliberately contains no
/// property data, so opening the app is calm and fast on mobile and web.
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.texts;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < AppBreakpoints.compact;
    const gap = SizedBox(height: AppSpacing.xxl);

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          child: AppContent(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LandingHeader(compact: compact),
                const SizedBox(height: AppSpacing.xxl),
                _Hero(wide: width >= AppBreakpoints.medium),
                gap,
                const _FeatureSection(),
                gap,
                const _BrowseSection(),
                gap,
                const _HowItWorksSection(),
                gap,
                const _ClosingCallout(),
                const SizedBox(height: AppSpacing.xl),
                Divider(color: scheme.outlineVariant),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Rental App  ·  A calmer way to find your next place',
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LandingHeader extends StatelessWidget {
  const _LandingHeader({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppLogo(size: compact ? 36 : 42, showWordmark: !compact),
        const Spacer(),
        TextButton(
          onPressed: () => context.go('/login?from=%2Fhome'),
          child: const Text('Sign in'),
        ),
        SizedBox(width: compact ? AppSpacing.xs : AppSpacing.sm),
        FilledButton(
          onPressed: () async {
            // Ensure a brand-new account is created instead of reusing the
            // currently signed-in session.
            await Supabase.instance.client.auth.signOut();
            if (context.mounted) context.go('/signup?from=%2Fhome');
          },
          child: Text(compact ? 'Join' : 'Get started'),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.texts;

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.10),
            borderRadius: AppRadius.rPill,
          ),
          child: Text(
            'RENT  ·  BUY  ·  COMMERCIAL',
            style: text.labelSmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Find a place that\nfeels like home.',
          style: (wide ? text.displayMedium : text.headlineLarge)?.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.12,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Text(
            'Skip the endless scrolling. Search with the filters that matter '
            'to you, compare your shortlist side by side, and talk directly '
            'to owners — all in one calm, modern space.',
            style: text.bodyLarge?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            FilledButton.icon(
              onPressed: () => context.go('/properties?type=rent'),
              icon: const Icon(Icons.search_rounded),
              label: const Text('Explore homes'),
            ),
            OutlinedButton.icon(
              onPressed: () => context.go('/add-property'),
              icon: const Icon(Icons.add_home_outlined),
              label: const Text('List a property'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _TrustNote(icon: Icons.verified_outlined, label: 'Verified owners'),
            _TrustNote(icon: Icons.lock_outline, label: 'Your data, protected'),
            _TrustNote(
              icon: Icons.photo_library_outlined,
              label: 'Real photos',
            ),
          ],
        ),
      ],
    );

    final brandPanel = Container(
      width: wide ? 420 : double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primaryContainer, scheme.secondaryContainer],
        ),
        borderRadius: AppRadius.rXxl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            elevation: 8,
            borderRadius: AppRadius.rXxl,
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              AppLogo.assetPath,
              width: wide ? 220 : 180,
              height: wide ? 220 : 180,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Your next chapter\nstarts here.',
            textAlign: TextAlign.center,
            style: (wide ? text.headlineSmall : text.titleLarge)?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'A marketplace designed around clarity, not clutter.',
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );

    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: copy),
          const SizedBox(width: AppSpacing.xxxl),
          brandPanel,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        copy,
        const SizedBox(height: AppSpacing.xxl),
        brandPanel,
      ],
    );
  }
}

class _TrustNote extends StatelessWidget {
  const _TrustNote({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: scheme.primary),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: context.texts.labelMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _FeatureSection extends StatelessWidget {
  const _FeatureSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'A better way to choose',
          subtitle: 'Everything you need to decide with confidence.',
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= AppBreakpoints.medium
                ? 3
                : (constraints.maxWidth >= AppBreakpoints.compact ? 2 : 1);
            return GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: columns == 1 ? 2.4 : 1.55,
              children: const [
                _FeatureCard(
                  icon: Icons.tune_rounded,
                  title: 'Search with intent',
                  description:
                      'Filter by city, budget, bedrooms and furnishing instead '
                      'of scrolling through everything.',
                ),
                _FeatureCard(
                  icon: Icons.compare_arrows_rounded,
                  title: 'Compare clearly',
                  description:
                      'Save up to three homes and see price, location and '
                      'features side by side.',
                ),
                _FeatureCard(
                  icon: Icons.forum_outlined,
                  title: 'Talk to owners',
                  description:
                      'Ask questions and request a viewing without leaving '
                      'the app.',
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return AppSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: scheme.primary, size: 26),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            style: context.texts.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: Text(
              description,
              style: context.texts.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrowseSection extends StatelessWidget {
  const _BrowseSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'What are you looking for?',
          subtitle: 'Pick a path — we will take you to the right search.',
        ),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            _IntentCard(
              icon: Icons.keyboard_arrow_right_rounded,
              title: 'Rent a home',
              color: context.palette.badgeRent,
              onTap: () => context.go('/properties?type=rent'),
            ),
            _IntentCard(
              icon: Icons.shopping_bag_outlined,
              title: 'Buy a home',
              color: context.palette.badgeSale,
              onTap: () => context.go('/properties?type=buy'),
            ),
            _IntentCard(
              icon: Icons.storefront_outlined,
              title: 'Commercial space',
              color: context.palette.badgeCommercial,
              onTap: () => context.go('/properties?type=commercial'),
            ),
          ],
        ),
      ],
    );
  }
}

class _IntentCard extends StatelessWidget {
  const _IntentCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: AppSurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.18),
              foregroundColor: color,
              child: Icon(icon),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                title,
                style: context.texts.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HowItWorksSection extends StatelessWidget {
  const _HowItWorksSection();

  @override
  Widget build(BuildContext context) {
    const steps = [
      _Step(
        number: '01',
        title: 'Set your priorities',
        description: 'Budget, location, size — choose what matters most.',
      ),
      _Step(
        number: '02',
        title: 'Shortlist with confidence',
        description: 'Save favourites and compare them without the noise.',
      ),
      _Step(
        number: '03',
        title: 'Connect directly',
        description: 'Message the owner and arrange a viewing in a few taps.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppSectionHeader(
          title: 'Three simple steps',
          subtitle: 'From open-ended browsing to a place you love.',
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= AppBreakpoints.medium
                ? 3
                : (constraints.maxWidth >= AppBreakpoints.compact ? 2 : 1);
            return GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              mainAxisExtent: 152,
              children: steps.map((s) => _StepCard(step: s)).toList(),
            );
          },
        ),
      ],
    );
  }
}

class _Step {
  const _Step({
    required this.number,
    required this.title,
    required this.description,
  });

  final String number;
  final String title;
  final String description;
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.step});

  final _Step step;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return AppSurfaceCard(
      elevated: false,
      borderColor: scheme.outlineVariant,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            step.number,
            style: context.texts.titleLarge?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.title,
                  style: context.texts.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  step.description,
                  style: context.texts.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClosingCallout extends StatelessWidget {
  const _ClosingCallout();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: AppRadius.rXxl,
      ),
      child: Column(
        children: [
          Text(
            'Ready when you are.',
            textAlign: TextAlign.center,
            style: context.texts.headlineSmall?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Create a free account to save favourites, compare homes and '
            'message owners.',
            textAlign: TextAlign.center,
            style: context.texts.bodyMedium?.copyWith(
              color: scheme.onPrimary.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.onPrimary,
              foregroundColor: scheme.primary,
            ),
            onPressed: () => context.go('/signup?from=%2Fhome'),
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text('Create free account'),
          ),
        ],
      ),
    );
  }
}
