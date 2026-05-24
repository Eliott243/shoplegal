import '../../../core/constants/plans.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.plan,
  });

  final String id;
  final String email;
  final String fullName;
  final PlanTier plan;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      email: json['email'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      plan: PlanTier.fromString(json['plan'] as String?) ?? PlanTier.trial,
    );
  }
}
