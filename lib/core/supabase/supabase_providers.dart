import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env_config.dart';
import 'supabase_bootstrap.dart';

final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  return SupabaseBootstrap.client;
});

final supabaseConfiguredProvider = Provider<bool>((ref) {
  return EnvConfig.isConfigured && SupabaseBootstrap.client != null;
});

final authStateProvider = StreamProvider<AuthState>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return Stream.value(const AuthState(AuthChangeEvent.signedOut, null));
  }

  // Emit current session immediately (web can lag before first stream event).
  return Stream.multi((controller) {
    final existing = client.auth.currentSession;
    if (existing != null) {
      controller.add(AuthState(AuthChangeEvent.signedIn, existing));
    } else {
      controller.add(const AuthState(AuthChangeEvent.signedOut, null));
    }
    final sub = client.auth.onAuthStateChange.listen(
      controller.add,
      onError: controller.addError,
    );
    controller.onCancel = () => sub.cancel();
  });
});

final currentUserProvider = Provider<User?>((ref) {
  return ref.watch(authStateProvider).valueOrNull?.session?.user ??
      SupabaseBootstrap.client?.auth.currentUser;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(currentUserProvider) != null;
});
