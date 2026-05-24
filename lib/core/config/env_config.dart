import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Runtime configuration from `.env` (loaded in main.dart).
abstract final class EnvConfig {
  static bool get isConfigured {
    final url = supabaseUrl;
    final key = supabaseAnonKey;
    return url.isNotEmpty &&
        key.isNotEmpty &&
        !url.contains('YOUR_PROJECT') &&
        key != 'your_supabase_anon_key';
  }

  static String get supabaseUrl => dotenv.env['SUPABASE_URL']?.trim() ?? '';

  static String get supabaseAnonKey =>
      dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';
}
