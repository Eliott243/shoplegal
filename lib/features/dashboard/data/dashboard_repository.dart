import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/plans.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../subscription/data/subscription_repository.dart';
import '../domain/dashboard_stats.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return DashboardRepository(client);
});

final dashboardStatsProvider =
    FutureProvider.autoDispose<DashboardStats>((ref) async {
  final repo = ref.watch(dashboardRepositoryProvider);
  if (repo == null) {
    throw Exception('Supabase is not configured. Add keys to .env');
  }
  return repo.fetchStats();
});

class DashboardRepository {
  DashboardRepository(this._client);

  final SupabaseClient _client;

  Future<DashboardStats> fetchStats() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw Exception('Not signed in');
    }

    final userId = user.id;

    try {
      final profileRow = await _client
          .from('profiles')
          .select('full_name, plan')
          .eq('id', userId)
          .single();

      final clients = await _client
          .from('clients')
          .select('id')
          .eq('user_id', userId);

      final audits = await _client
          .from('audits')
          .select('id, store_url, overall_score, status, created_at, clients(name)')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(5);

      final subRow = await _client
          .from('subscriptions')
          .select('status, trial_ends_at, plan_tier')
          .eq('user_id', userId)
          .maybeSingle();

      final usage = await _fetchMonthlyUsage(userId);

      final profile = Map<String, dynamic>.from(profileRow);

      final plan =
          PlanTier.fromString(profile['plan'] as String?) ?? PlanTier.trial;
      final fullName = profile['full_name'] as String? ?? '';

      final subStatus = subRow == null
          ? const SubscriptionStatus(status: 'incomplete')
          : SubscriptionStatus(
              status: subRow['status'] as String? ?? 'incomplete',
              planTier: PlanTier.fromString(subRow['plan_tier'] as String?) ??
                  plan,
              trialEndsAt: subRow['trial_ends_at'] != null
                  ? DateTime.parse(subRow['trial_ends_at'] as String)
                  : null,
            );

      final auditCount = await _countAudits(userId);

      return DashboardStats(
        fullName: fullName,
        plan: plan,
        clientCount: clients.length,
        auditCount: auditCount,
        monthlyAuditsUsed: usage.audits,
        monthlyAiMessagesUsed: usage.ai,
        recentAudits: audits.map((a) {
          final m = Map<String, dynamic>.from(a as Map);
          String? clientName;
          final clients = m['clients'];
          if (clients is Map) {
            clientName = clients['name'] as String?;
          }
          return RecentAuditSummary(
            id: m['id'] as String,
            storeUrl: m['store_url'] as String,
            clientName: clientName,
            overallScore: m['overall_score'] as int?,
            status: m['status'] as String? ?? 'pending',
            createdAt: DateTime.parse(m['created_at'] as String),
          );
        }).toList(),
        subscriptionLabel: subStatus.displayLabel,
        subscriptionActive: subStatus.isActive,
        trialEndsAt: subStatus.trialEndsAt,
      );
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception(e.toString());
    }
  }

  Future<({int audits, int ai})> _fetchMonthlyUsage(String userId) async {
    final now = DateTime.now();
    final periodStart =
        DateTime(now.year, now.month, 1).toIso8601String().split('T').first;

    final row = await _client
        .from('usage_tracking')
        .select('audits_count, ai_messages_count')
        .eq('user_id', userId)
        .eq('period_start', periodStart)
        .maybeSingle();

    if (row == null) return (audits: 0, ai: 0);
    return (
      audits: row['audits_count'] as int? ?? 0,
      ai: row['ai_messages_count'] as int? ?? 0,
    );
  }

  Future<int> _countAudits(String userId) async {
    final res =
        await _client.from('audits').select('id').eq('user_id', userId);
    return (res as List).length;
  }
}
