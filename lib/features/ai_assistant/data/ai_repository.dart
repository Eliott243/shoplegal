import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../domain/ai_entities.dart';

final aiRepositoryProvider = Provider<AiRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) throw StateError('Supabase not configured');
  return AiRepository(client);
});

final aiConversationsProvider =
    FutureProvider.autoDispose<List<AiConversationEntity>>((ref) {
  return ref.watch(aiRepositoryProvider).fetchConversations();
});

final aiMessagesProvider = FutureProvider.autoDispose
    .family<List<AiMessageEntity>, String>((ref, conversationId) {
  return ref.watch(aiRepositoryProvider).fetchMessages(conversationId);
});

class AiRepository {
  AiRepository(this._client);

  final SupabaseClient _client;

  Future<List<AiConversationEntity>> fetchConversations() async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    try {
      final rows = await _client
          .from('ai_conversations')
          .select()
          .eq('user_id', user.id)
          .order('updated_at', ascending: false);

      return (rows as List)
          .map((r) =>
              AiConversationEntity.fromJson(Map<String, dynamic>.from(r)))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }

  Future<List<AiMessageEntity>> fetchMessages(String conversationId) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    try {
      final rows = await _client
          .from('ai_messages')
          .select()
          .eq('user_id', user.id)
          .eq('conversation_id', conversationId)
          .order('created_at');

      return (rows as List)
          .map((r) => AiMessageEntity.fromJson(Map<String, dynamic>.from(r)))
          .toList();
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    }
  }

  Future<({String conversationId, AiMessageEntity message})> sendMessage({
    String? conversationId,
    required String message,
    String? clientId,
  }) async {
    try {
    final res = await _client.functions.invoke(
      'ai-chat',
      body: {
        if (conversationId != null) 'conversation_id': conversationId,
        'message': message,
        if (clientId != null) 'client_id': clientId,
      },
    );

    if (res.status == 403) {
      throw Exception('subscription_required');
    }
    if (res.status != 200) {
      throw Exception(res.data?['error'] ?? 'AI request failed');
    }

    final convId = res.data['conversation_id'] as String;
    final msg = AiMessageEntity.fromJson(
      Map<String, dynamic>.from(res.data['message'] as Map),
    );
    return (conversationId: convId, message: msg);
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception(e.toString());
    }
  }
}
