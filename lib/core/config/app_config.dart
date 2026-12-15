import 'package:flutter/foundation.dart';

abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_KEY');
  static const hasSupabase = supabaseUrl != '' && supabaseKey != '';

  /// Demo mode must be enabled explicitly and never works in release builds.
  static const demoMode = !kReleaseMode && bool.fromEnvironment('DEMO_MODE');
}
