class ShopifyAudit {
  const ShopifyAudit({
    required this.id,
    required this.storeName,
    required this.overallScore,
    required this.seoScore,
    required this.speedScore,
    required this.uxScore,
    required this.conversionScore,
    required this.recommendations,
    required this.createdAt,
  });

  final String id;
  final String storeName;
  final int overallScore;
  final int seoScore;
  final int speedScore;
  final int uxScore;
  final int conversionScore;
  final List<AuditRecommendation> recommendations;
  final DateTime createdAt;
}

class AuditRecommendation {
  const AuditRecommendation({
    required this.title,
    required this.description,
    required this.priority,
    required this.category,
  });

  final String title;
  final String description;
  final AuditPriority priority;
  final String category;
}

enum AuditPriority { critical, high, medium, low }
