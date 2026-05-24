/// SaaS plan tiers — Solo $29/mo, Agency $79/mo, 14-day trial.
enum PlanTier {
  trial,
  solo,
  agency;

  String get displayName => switch (this) {
        PlanTier.trial => 'Trial',
        PlanTier.solo => 'Solo',
        PlanTier.agency => 'Agency',
      };

  int get monthlyPriceUsd => switch (this) {
        PlanTier.trial => 0,
        PlanTier.solo => 29,
        PlanTier.agency => 79,
      };

  int get maxClients => switch (this) {
        PlanTier.trial => 10,
        PlanTier.solo => 10,
        PlanTier.agency => 999999,
      };

  int get maxStores => switch (this) {
        PlanTier.trial => 3,
        PlanTier.solo => 3,
        PlanTier.agency => 999999,
      };

  bool get hasPremiumFeatures =>
      this == PlanTier.solo || this == PlanTier.agency || this == PlanTier.trial;

  static PlanTier? fromString(String? value) => switch (value) {
        'solo' => PlanTier.solo,
        'agency' => PlanTier.agency,
        'trial' => PlanTier.trial,
        _ => null,
      };
}
