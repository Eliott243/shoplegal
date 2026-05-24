import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../domain/audit_score_utils.dart';

class PageSpeedScoreCard extends StatelessWidget {
  const PageSpeedScoreCard({
    super.key,
    required this.label,
    required this.value,
    this.score,
  });

  final String label;
  final String value;
  final int? score;

  @override
  Widget build(BuildContext context) {
    final accent = score != null
        ? AuditScoreUtils.colorForScore(score!)
        : const Color(0xFF6366F1);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class PerformanceScoreHero extends StatelessWidget {
  const PerformanceScoreHero({super.key, required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final color = AuditScoreUtils.colorForScore(score);
    final label = AuditScoreUtils.labelForScore(score);

    return Column(
      children: [
        SizedBox(
          width: 120,
          height: 120,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: score / 100,
                strokeWidth: 6,
                backgroundColor: color.withValues(alpha: 0.15),
                color: color,
              ),
              Text(
                '$score',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Performance · $label',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AuditScoreUtils.interpretationForScore(score),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
