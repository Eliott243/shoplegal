import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/plans.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_button.dart';
import '../../subscription/data/subscription_repository.dart';

class PricingPage extends ConsumerWidget {
  const PricingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose your plan')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Shopify Freelancer OS',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Audits Shopify + AI Assistant require Solo or Agency after trial',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xxl),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _PlanCard(
                        title: 'Solo',
                        price: 29,
                        features: const [
                          '1 user',
                          '10 clients',
                          '3 Shopify stores',
                          'Unlimited audits',
                          'AI Assistant',
                        ],
                        onSelect: () => _checkout(ref, context, PlanTier.solo),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: _PlanCard(
                        title: 'Agency',
                        price: 79,
                        highlighted: true,
                        features: const [
                          'Unlimited users',
                          'Unlimited clients',
                          'Unlimited stores',
                          'Client portal (soon)',
                          'Advanced reports',
                        ],
                        onSelect: () => _checkout(ref, context, PlanTier.agency),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  '14-day free trial · Cancel anytime',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _checkout(
    WidgetRef ref,
    BuildContext context,
    PlanTier plan,
  ) async {
    try {
      final origin = Uri.base.origin;
      final url = await ref.read(subscriptionRepositoryProvider).createCheckoutSession(
            plan: plan,
            successUrl: '$origin/settings?checkout=success',
            cancelUrl: '$origin/pricing',
          );
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Checkout: $e')),
        );
      }
    }
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.price,
    required this.features,
    required this.onSelect,
    this.highlighted = false,
  });

  final String title;
  final int price;
  final List<String> features;
  final VoidCallback onSelect;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        border: Border.all(
          color: highlighted
              ? AppColors.accent
              : Theme.of(context).dividerColor,
          width: highlighted ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '\$$price',
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
          ),
          const Text('/ month'),
          const SizedBox(height: AppSpacing.lg),
          ...features.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                children: [
                  const Icon(Icons.check, size: 16, color: AppColors.success),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(f, style: const TextStyle(fontSize: 13))),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Subscribe',
            variant: highlighted ? AppButtonVariant.accent : AppButtonVariant.primary,
            isExpanded: true,
            onPressed: onSelect,
          ),
        ],
      ),
    );
  }
}
