import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/validation/input_validators.dart';
import '../domain/user_profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return ProfileRepository(client);
});

final userProfileProvider = FutureProvider.autoDispose<UserProfile>((ref) async {
  final repo = ref.watch(profileRepositoryProvider);
  if (repo == null) throw Exception('Supabase is not configured');
  return repo.fetchProfile();
});

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  Future<UserProfile> fetchProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    try {
      final row = await _client
          .from('profiles')
          .select('id, email, full_name, plan')
          .eq('id', user.id)
          .single();
      return UserProfile.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }

  Future<void> updateFullName(String fullName) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    final sanitized = InputValidators.sanitizeText(fullName, maxLength: 200);
    if (sanitized.isEmpty) {
      throw Exception('Name cannot be empty');
    }

    try {
      await _client.from('profiles').update({
        'full_name': sanitized,
      }).eq('id', user.id);

      await _client.from('activity_logs').insert({
        'user_id': user.id,
        'action': 'settings.updated',
        'metadata': {'field': 'full_name'},
      });
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }
}
