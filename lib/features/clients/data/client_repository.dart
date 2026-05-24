import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/validation/input_validators.dart';
import '../domain/client_entity.dart';

final clientRepositoryProvider = Provider<ClientRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) throw StateError('Supabase not configured');
  return ClientRepository(client);
});

final clientsListProvider = FutureProvider.autoDispose<List<ClientEntity>>((ref) {
  return ref.watch(clientRepositoryProvider).fetchAll();
});

class ClientRepository {
  ClientRepository(this._client);

  final SupabaseClient _client;

  Future<List<ClientEntity>> fetchAll() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    try {
      final rows = await _client
          .from('clients')
          .select()
          .eq('user_id', user.id)
          .order('updated_at', ascending: false);

      return (rows as List)
          .map((r) => ClientEntity.fromJson(Map<String, dynamic>.from(r)))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }

  Future<ClientEntity> update({
    required String id,
    required String name,
    String? email,
    String? company,
    String? shopifyStoreUrl,
    String? internalNotes,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    final url = shopifyStoreUrl != null && shopifyStoreUrl.isNotEmpty
        ? InputValidators.normalizeShopifyUrl(shopifyStoreUrl)
        : null;

    try {
      final row = await _client
          .from('clients')
          .update({
            'name': InputValidators.sanitizeText(name, maxLength: 200),
            'email': email?.trim().isEmpty == true ? null : email?.trim(),
            'company': company?.trim().isEmpty == true ? null : company?.trim(),
            'shopify_store_url': url,
            'internal_notes': internalNotes != null
                ? InputValidators.sanitizeText(internalNotes)
                : null,
          })
          .eq('id', id)
          .eq('user_id', user.id)
          .select()
          .single();

      await _client.from('activity_logs').insert({
        'user_id': user.id,
        'action': 'client.updated',
        'resource_type': 'client',
        'resource_id': id,
      });

      return ClientEntity.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }

  Future<ClientEntity> create({
    required String name,
    String? email,
    String? company,
    String? shopifyStoreUrl,
    String? internalNotes,
  }) async {
    final user = _client.auth.currentUser!;
    final url = shopifyStoreUrl != null && shopifyStoreUrl.isNotEmpty
        ? InputValidators.normalizeShopifyUrl(shopifyStoreUrl)
        : null;

    try {
    final row = await _client.from('clients').insert({
      'user_id': user.id,
      'name': InputValidators.sanitizeText(name, maxLength: 200),
      'email': email?.trim(),
      'company': company?.trim(),
      'shopify_store_url': url,
      'internal_notes': internalNotes != null
          ? InputValidators.sanitizeText(internalNotes)
          : null,
    }).select().single();

    await _client.from('activity_logs').insert({
      'user_id': user.id,
      'action': 'client.created',
      'resource_type': 'client',
      'resource_id': row['id'],
    });

    return ClientEntity.fromJson(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }

  Future<void> delete(String id) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    try {
    await _client.from('clients').delete().eq('id', id).eq('user_id', user.id);
    await _client.from('activity_logs').insert({
      'user_id': user.id,
      'action': 'client.deleted',
      'resource_type': 'client',
      'resource_id': id,
    });
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }
}
