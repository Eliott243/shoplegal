import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_exception.dart' show mapAuthError;
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/result.dart';

final authRepositoryProvider = Provider<AuthRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return null;
  return AuthRepository(client);
});

/// Result of email sign-up (Supabase may require email confirmation).
class SignUpResult {
  const SignUpResult({
    required this.needsEmailConfirmation,
    this.session,
  });

  final bool needsEmailConfirmation;
  final Session? session;
}

/// Email + password authentication only (no OAuth).
class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  String? get _emailRedirectUrl {
    if (kIsWeb) return Uri.base.origin;
    return null;
  }

  Future<Result<SignUpResult>> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim()},
        emailRedirectTo: _emailRedirectUrl,
      );

      final session = response.session;
      final needsConfirm = session == null && response.user != null;

      if (session != null) {
        await _logActivity('auth.sign_up');
      }

      return Success(
        SignUpResult(
          needsEmailConfirmation: needsConfirm,
          session: session,
        ),
      );
    } on AuthException catch (e) {
      return Failure(mapAuthError(e), e);
    } catch (e) {
      return Failure(mapAuthError(e), e);
    }
  }

  Future<Result<void>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      if (response.session == null) {
        return const Failure(
          'Connexion impossible. Confirmez votre email si vous venez de vous inscrire.',
        );
      }
      await _logActivity('auth.sign_in');
      return const Success(null);
    } on AuthException catch (e) {
      return Failure(mapAuthError(e), e);
    } catch (e) {
      return Failure(mapAuthError(e), e);
    }
  }

  Future<Result<void>> signOut() async {
    try {
      await _logActivity('auth.sign_out');
      await _client.auth.signOut();
      return const Success(null);
    } on AuthException catch (e) {
      return Failure(mapAuthError(e), e);
    } catch (e) {
      return Failure(mapAuthError(e), e);
    }
  }

  Future<Result<void>> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: _emailRedirectUrl,
      );
      return const Success(null);
    } on AuthException catch (e) {
      return Failure(mapAuthError(e), e);
    } catch (e) {
      return Failure(mapAuthError(e), e);
    }
  }

  Future<Result<void>> markOnboardingComplete() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return const Failure('Non connecté');
      await _client.from('profiles').update({
        'onboarding_completed': true,
      }).eq('id', user.id);
      return const Success(null);
    } catch (e) {
      return Failure(mapAuthError(e), e);
    }
  }

  Future<bool> isOnboardingComplete() async {
    final user = _client.auth.currentUser;
    if (user == null) return false;
    try {
      final row = await _client
          .from('profiles')
          .select('onboarding_completed')
          .eq('id', user.id)
          .maybeSingle();
      return row?['onboarding_completed'] as bool? ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _logActivity(String action) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    try {
      await _client.from('activity_logs').insert({
        'user_id': user.id,
        'action': action,
      });
    } catch (_) {}
  }
}
