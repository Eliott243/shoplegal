import '../../../core/constants/plans.dart';

class RecentAuditSummary {
  const RecentAuditSummary({
    required this.id,
    required this.storeUrl,
    this.clientName,
    this.overallScore,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String storeUrl;
  final String? clientName;
  final int? overallScore;
  final String status;
  final DateTime createdAt;
}

class DashboardStats {
  const DashboardStats({
    required this.fullName,
    required this.plan,
    required this.clientCount,
    required this.auditCount,
    required this.monthlyAuditsUsed,
    required this.monthlyAiMessagesUsed,
    required this.recentAudits,
    required this.subscriptionLabel,
    required this.subscriptionActive,
    this.trialEndsAt,
  });

  final String fullName;
  final PlanTier plan;
  final int clientCount;
  final int auditCount;
  final int monthlyAuditsUsed;
  final int monthlyAiMessagesUsed;
  final List<RecentAuditSummary> recentAudits;
  final String subscriptionLabel;
  final bool subscriptionActive;
  final DateTime? trialEndsAt;

  String get greetingName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'there';
    return trimmed.split(' ').first;
  }

  int? get trialDaysRemaining {
    if (trialEndsAt == null) return null;
    final days = trialEndsAt!.difference(DateTime.now()).inDays;
    return days < 0 ? 0 : days;
  }
}
