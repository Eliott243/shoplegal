import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../domain/audit_entity.dart';

final auditRepositoryProvider = Provider<AuditRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) throw StateError('Supabase not configured');
  return AuditRepository(client);
});

final auditsListProvider = FutureProvider.autoDispose<List<AuditEntity>>((ref) {
  return ref.watch(auditRepositoryProvider).fetchAll();
});

final clientAuditsProvider = FutureProvider.autoDispose
    .family<List<AuditEntity>, String>((ref, clientId) {
  return ref.watch(auditRepositoryProvider).fetchByClient(clientId);
});

class AuditRepository {
  AuditRepository(this._client);

  final SupabaseClient _client;

  Future<List<AuditEntity>> fetchAll() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    try {
      final rows = await _client
          .from('audits')
          .select('*, audit_reports(recommendations, summary), clients(name)')
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(50);

      return (rows as List).map((r) {
        final map = Map<String, dynamic>.from(r);
        return AuditEntity.fromJson(map);
      }).toList();
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }

  Future<List<AuditEntity>> fetchByClient(String clientId) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    try {
      final rows = await _client
          .from('audits')
          .select('*, audit_reports(recommendations, summary), clients(name)')
          .eq('user_id', user.id)
          .eq('client_id', clientId)
          .order('created_at', ascending: false);

      return (rows as List).map((r) {
        return AuditEntity.fromJson(Map<String, dynamic>.from(r));
      }).toList();
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }

  Future<AuditEntity> runAudit({
    required String storeUrl,
    required String clientId,
  }) async {
    try {
    final res = await _client.functions.invoke(
      'run-shopify-audit',
      body: {'store_url': storeUrl, 'client_id': clientId},
    );

    if (res.status == 403) {
      throw Exception('subscription_required');
    }
    if (res.status == 422) {
      throw Exception(
        res.data?['error'] ??
            'Could not reach this store. Check the URL and try again.',
      );
    }
    if (res.status != 200) {
      throw Exception(
        res.data?['error'] ??
            'Could not reach this store. Check the URL and try again.',
      );
    }

    final auditJson = res.data['audit'] as Map<String, dynamic>;
    return AuditEntity.fromJson(auditJson);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception(e.toString());
    }
  }
}
