class ClientEntity {
  const ClientEntity({
    required this.id,
    required this.name,
    this.email,
    this.company,
    this.shopifyStoreUrl,
    this.internalNotes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? email;
  final String? company;
  final String? shopifyStoreUrl;
  final String? internalNotes;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory ClientEntity.fromJson(Map<String, dynamic> json) {
    return ClientEntity(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String?,
      company: json['company'] as String?,
      shopifyStoreUrl: json['shopify_store_url'] as String?,
      internalNotes: json['internal_notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}
