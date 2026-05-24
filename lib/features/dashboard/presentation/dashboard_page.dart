import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/page_scaffold.dart';
import '../../shopify_audit/domain/audit_score_utils.dart';
import '../../../shared/widgets/skeleton_loader.dart';
import '../../../shared/widgets/stat_card.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_stats.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  Future<void> _refresh() async {
    try {
      ref.invalidate(dashboardStatsProvider);
      await ref.read(dashboardStatsProvider.future);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not refresh: $e')),
      );
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    final isMobile = ResponsiveBreakpoints.of(context).isMobile;

    return PageScaffold(
      onRefresh: _refresh,
      child: AsyncView(
        value: statsAsync,
        loading: const DashboardSkeleton(),
        errorBuilder: (e) => EmptyState(
          title: 'Could not load dashboard',
          description: e.toString(),
          icon: Icons.cloud_off_outlined,
          actionLabel: 'Retry',
          onAction: () {
            ref.invalidate(dashboardStatsProvider);
          },
        ),
        builder: (stats) => _DashboardContent(
          stats: stats,
          isMobile: isMobile,
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.stats,
    required this.isMobile,
  });

  final DashboardStats stats;
  final bool isMobile;

  @override
  Widget build(BuildContext context) {
    final crossAxisCount = isMobile ? 2 : 4;
    final plan = stats.plan;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppPageHeader(
          title: 'Welcome back, ${stats.greetingName}',
          subtitle: 'Your Shopify freelance workspace',
          actions: [
            AppButton(
              label: 'Add client',
              icon: Icons.person_add_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go(AppRoutes.clients),
            ),
            AppButton(
              label: 'New audit',
              icon: Icons.analytics_outlined,
              onPressed: () => context.go(AppRoutes.shopifyAudit),
            ),
          ],
        ),
        if (!stats.subscriptionActive) ...[
          _TrialBanner(stats: stats),
          const SizedBox(height: AppSpacing.lg),
        ] else if (stats.trialDaysRemaining != null &&
            stats.trialDaysRemaining! <= 7) ...[
          _TrialBanner(stats: stats),
          const SizedBox(height: AppSpacing.lg),
        ],
        GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.lg,
          crossAxisSpacing: AppSpacing.lg,
          childAspectRatio: isMobile ? 1.35 : 1.75,
          children: [
            StatCard(
              label: 'Clients',
              value: '${stats.clientCount}',
              trend: 'of ${plan.maxClients} on ${plan.displayName}',
              icon: Icons.people_outline_rounded,
            ),
            StatCard(
              label: 'Audits',
              value: '${stats.auditCount}',
              trend: '${stats.monthlyAuditsUsed} this month',
              icon: Icons.analytics_outlined,
              delay: 50,
            ),
            StatCard(
              label: 'Plan',
              value: plan.displayName,
              trend: stats.subscriptionLabel,
              icon: Icons.verified_outlined,
              delay: 100,
            ),
            StatCard(
              label: 'AI messages',
              value: '${stats.monthlyAiMessagesUsed}',
              trend: 'this month',
              icon: Icons.auto_awesome_outlined,
              delay: 150,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),
        Row(
          children: [
            Text('Recent audits', style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            TextButton(
              onPressed: () => context.go(AppRoutes.shopifyAudit),
              child: const Text('View all'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (stats.recentAudits.isEmpty)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('No audits yet'),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Run your first Shopify store audit to see scores here.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Run audit',
                  icon: Icons.play_arrow_rounded,
                  variant: AppButtonVariant.accent,
                  onPressed: () => context.go(AppRoutes.shopifyAudit),
                ),
              ],
            ),
          )
        else
          ...stats.recentAudits.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppCard(
                onTap: () => context.go(AppRoutes.shopifyAudit),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.lg,
                ),
                child: Row(
                  children: [
                    if (a.overallScore != null) ...[
                      _DashboardScoreBadge(score: a.overallScore!),
                      const SizedBox(width: AppSpacing.md),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (a.clientName != null)
                            Text(
                              a.clientName!,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          Text(
                            a.storeUrl,
                            style: const TextStyle(fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            DateFormat.MMMd().add_jm().format(a.createdAt),
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    if (a.overallScore != null)
                      Text(
                        AuditScoreUtils.labelForScore(a.overallScore!),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AuditScoreUtils.colorForScore(a.overallScore!),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DashboardScoreBadge extends StatelessWidget {
  const _DashboardScoreBadge({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final color = AuditScoreUtils.colorForScore(score);
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: score / 100,
            strokeWidth: 3,
            color: color,
            backgroundColor: color.withValues(alpha: 0.15),
          ),
          Text(
            '$score',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrialBanner extends StatelessWidget {
  const _TrialBanner({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final days = stats.trialDaysRemaining;
    final message = !stats.subscriptionActive
        ? 'Trial or subscription inactive — upgrade to run audits and AI.'
        : days != null
            ? 'Trial ends in $days day${days == 1 ? '' : 's'} — upgrade to keep access.'
            : 'Upgrade for unlimited audits and AI on Agency.';

    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.warning),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(message, style: Theme.of(context).textTheme.bodyMedium),
          ),
          AppButton(
            label: 'Upgrade',
            variant: AppButtonVariant.accent,
            onPressed: () => context.go(AppRoutes.pricing),
          ),
        ],
      ),
    );
  }
}
