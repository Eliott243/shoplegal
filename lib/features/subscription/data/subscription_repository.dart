import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/plans.dart';
import '../../../core/supabase/supabase_providers.dart'
    show isAuthenticatedProvider, supabaseClientProvider, supabaseConfiguredProvider;

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) throw StateError('Supabase not configured');
  return SubscriptionRepository(client);
});

final subscriptionStatusProvider = FutureProvider<SubscriptionStatus>((ref) async {
  if (!ref.watch(supabaseConfiguredProvider)) {
    return const SubscriptionStatus(status: 'incomplete');
  }
  if (!ref.watch(isAuthenticatedProvider)) {
    return const SubscriptionStatus(status: 'incomplete');
  }
  try {
    return await ref.watch(subscriptionRepositoryProvider).fetchStatus();
  } catch (_) {
    return const SubscriptionStatus(status: 'incomplete');
  }
});

final hasActiveSubscriptionProvider = Provider<AsyncValue<bool>>((ref) {
  return ref.watch(subscriptionStatusProvider).whenData((s) => s.isActive);
});

class SubscriptionStatus {
  const SubscriptionStatus({
    required this.status,
    this.planTier = PlanTier.trial,
    this.trialEndsAt,
    this.currentPeriodEnd,
    this.cancelAtPeriodEnd = false,
  });

  final String status;
  final PlanTier planTier;
  final DateTime? trialEndsAt;
  final DateTime? currentPeriodEnd;
  final bool cancelAtPeriodEnd;

  bool get isActive {
    if (status == 'active') return true;
    if (status == 'trialing') {
      if (trialEndsAt == null) return true;
      return trialEndsAt!.isAfter(DateTime.now());
    }
    return false;
  }

  bool get canUsePremiumFeatures => isActive;

  String get displayLabel {
    if (isActive && status == 'trialing') {
      return 'Trial · ${planTier.displayName}';
    }
    if (isActive) return planTier.displayName;
    if (status == 'past_due') return 'Past due';
    if (status == 'canceled') return 'Canceled';
    return 'Inactive';
  }
}

class SubscriptionRepository {
  SubscriptionRepository(this._client);

  final SupabaseClient _client;

  Future<SubscriptionStatus> fetchStatus() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const SubscriptionStatus(status: 'incomplete');
    }

    final row = await _client
        .from('subscriptions')
        .select('status, trial_ends_at, current_period_end, cancel_at_period_end, plan_tier')
        .eq('user_id', user.id)
        .maybeSingle();

    if (row == null) {
      return const SubscriptionStatus(status: 'incomplete');
    }

    return SubscriptionStatus(
      status: row['status'] as String? ?? 'incomplete',
      planTier: PlanTier.fromString(row['plan_tier'] as String?) ?? PlanTier.trial,
      trialEndsAt: row['trial_ends_at'] != null
          ? DateTime.parse(row['trial_ends_at'] as String)
          : null,
      currentPeriodEnd: row['current_period_end'] != null
          ? DateTime.parse(row['current_period_end'] as String)
          : null,
      cancelAtPeriodEnd: row['cancel_at_period_end'] as bool? ?? false,
    );
  }

  Future<String> createCheckoutSession({
    required PlanTier plan,
    required String successUrl,
    required String cancelUrl,
  }) async {
    final planKey = plan == PlanTier.agency ? 'agency' : 'solo';
    final res = await _client.functions.invoke(
      'create-checkout-session',
      body: {
        'plan': planKey,
        'success_url': successUrl,
        'cancel_url': cancelUrl,
      },
    );
    if (res.status != 200) {
      throw Exception(res.data?['error'] ?? 'Checkout failed');
    }
    return res.data['url'] as String;
  }

  Future<String> createPortalSession({required String returnUrl}) async {
    final res = await _client.functions.invoke(
      'create-portal-session',
      body: {'return_url': returnUrl},
    );
    if (res.status != 200) {
      throw Exception(res.data?['error'] ?? 'Portal failed');
    }
    return res.data['url'] as String;
  }
}
