import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app.dart';
import 'core/supabase/supabase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  GoogleFonts.config.allowRuntimeFetching = true;

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exception}');
  };

  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('dotenv: $e — copy .env.example to .env');
  }

  try {
    await SupabaseBootstrap.initialize();
  } catch (e, st) {
    debugPrint('Supabase init failed: $e\n$st');
  }

  runApp(const ProviderScope(child: ShopifyFreelancerApp()));
}
