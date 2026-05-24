import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/env_config.dart';

abstract final class SupabaseBootstrap {
  static Future<void> initialize() async {
    if (!EnvConfig.isConfigured) {
      debugPrint(
        '[ShopifyFreelancerOS] Supabase not configured. Copy .env.example to .env',
      );
      return;
    }

    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      anonKey: EnvConfig.supabaseAnonKey,
      authOptions: FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
        // Web: avoid hanging on implicit session recovery
        detectSessionInUri: kIsWeb,
      ),
    );
  }

  static SupabaseClient? get client {
    if (!EnvConfig.isConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }
}
