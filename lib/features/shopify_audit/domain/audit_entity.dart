class AuditRecommendationEntity {
  const AuditRecommendationEntity({
    required this.title,
    required this.description,
    required this.priority,
    required this.category,
  });

  final String title;
  final String description;
  final String priority;
  final String category;

  factory AuditRecommendationEntity.fromJson(Map<String, dynamic> json) {
    return AuditRecommendationEntity(
      title: json['title'] as String,
      description: json['description'] as String,
      priority: json['priority'] as String? ?? 'medium',
      category: json['category'] as String? ?? 'Performance',
    );
  }
}

class AuditEntity {
  const AuditEntity({
    required this.id,
    required this.storeUrl,
    required this.status,
    this.clientId,
    this.clientName,
    this.overallScore,
    this.speedScore,
    this.fcp,
    this.lcp,
    this.tbt,
    this.speedIndex,
    this.recommendations = const [],
    this.summary,
    required this.createdAt,
  });

  final String id;
  final String storeUrl;
  final String status;
  final String? clientId;
  final String? clientName;
  final int? overallScore;
  final int? speedScore;
  final String? fcp;
  final String? lcp;
  final String? tbt;
  final String? speedIndex;
  final List<AuditRecommendationEntity> recommendations;
  final String? summary;
  final DateTime createdAt;

  int? get performanceScore => overallScore ?? speedScore;

  factory AuditEntity.fromJson(Map<String, dynamic> json) {
    final reports = json['audit_reports'];
    Map<String, dynamic>? report;
    if (reports is List && reports.isNotEmpty) {
      report = Map<String, dynamic>.from(reports.first as Map);
    } else if (reports is Map) {
      report = Map<String, dynamic>.from(reports);
    }

    final recsRaw = report?['recommendations'];
    final recs = <AuditRecommendationEntity>[];
    if (recsRaw is List) {
      for (final r in recsRaw) {
        recs.add(AuditRecommendationEntity.fromJson(
          Map<String, dynamic>.from(r as Map),
        ));
      }
    }

    String? clientName;
    final clients = json['clients'];
    if (clients is Map) {
      clientName = clients['name'] as String?;
    }

    return AuditEntity(
      id: json['id'] as String,
      storeUrl: json['store_url'] as String,
      status: json['status'] as String? ?? 'pending',
      clientId: json['client_id'] as String?,
      clientName: clientName,
      overallScore: json['overall_score'] as int?,
      speedScore: json['speed_score'] as int?,
      fcp: json['fcp'] as String?,
      lcp: json['lcp'] as String?,
      tbt: json['tbt'] as String?,
      speedIndex: json['speed_index'] as String?,
      recommendations: recs,
      summary: report?['summary'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
