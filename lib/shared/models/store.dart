class ShopifyStore {
  const ShopifyStore({
    required this.id,
    required this.name,
    required this.url,
    required this.traffic,
    required this.performanceScore,
    required this.seoScore,
    required this.speedScore,
    required this.clientId,
  });

  final String id;
  final String name;
  final String url;
  final int traffic;
  final int performanceScore;
  final int seoScore;
  final int speedScore;
  final String clientId;
}
