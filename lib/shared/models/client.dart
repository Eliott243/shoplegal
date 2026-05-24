class Client {
  const Client({
    required this.id,
    required this.name,
    required this.email,
    required this.storeName,
    required this.status,
    required this.contractValue,
    required this.lastActivity,
  });

  final String id;
  final String name;
  final String email;
  final String storeName;
  final ClientStatus status;
  final double contractValue;
  final DateTime lastActivity;
}

enum ClientStatus { active, prospect, paused, churned }
