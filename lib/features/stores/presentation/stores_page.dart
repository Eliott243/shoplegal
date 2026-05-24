import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/data/mock_data.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/page_scaffold.dart';
import '../../../shared/widgets/score_indicator.dart';

class StoresPage extends StatelessWidget {
  const StoresPage({super.key});

  @override
  Widget build(BuildContext context) {
    final numberFormat = NumberFormat.compact();

    return PageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppPageHeader(
            title: 'Stores',
            subtitle: 'Monitor all connected Shopify stores',
            actions: [AppSearchField(hint: 'Search stores...')],
          ),
          ...MockData.stores.asMap().entries.map((e) {
            final store = e.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: AppCard(
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.storefront_outlined,
                          color: Color(0xFF6366F1)),
                    ),
                    const SizedBox(width: AppSpacing.xl),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(store.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 15)),
                          const SizedBox(height: 4),
                          Text(store.url,
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    _MetricColumn(
                      label: 'Traffic',
                      value: numberFormat.format(store.traffic),
                    ),
                    const SizedBox(width: AppSpacing.xxl),
                    ScoreIndicator(score: store.performanceScore, size: 44),
                    const SizedBox(width: AppSpacing.lg),
                    ScoreIndicator(score: store.seoScore, size: 44),
                    const SizedBox(width: AppSpacing.lg),
                    ScoreIndicator(score: store.speedScore, size: 44),
                    IconButton(
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      onPressed: () {},
                    ),
                  ],
                ),
              )
                  .animate()
                  .fadeIn(delay: (e.key * 60).ms)
                  .slideY(begin: 0.03, end: 0),
            );
          }),
        ],
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        Text(value,
            style: const TextStyle(
                fontWeight: FontWeight.w600, fontSize: 16)),
      ],
    );
  }
}
