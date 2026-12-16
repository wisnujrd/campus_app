import 'dart:convert';

import 'package:flutter/foundation.dart';

abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_KEY');
  static const backend = String.fromEnvironment(
    'SUPABASE_MODE',
    defaultValue: 'local',
  );
  static bool get hasSupabase {
    final url = Uri.tryParse(supabaseUrl);
    return !demoMode &&
        !kReleaseMode &&
        backend == 'local' &&
        url != null &&
        {'http', 'https'}.contains(url.scheme) &&
        {'127.0.0.1', 'localhost', '10.0.2.2', '::1'}.contains(url.host) &&
        url.userInfo.isEmpty &&
        !url.hasQuery &&
        !url.hasFragment &&
        isPublicKey(supabaseKey);
  }

  static bool isPublicKey(String key) {
    if (RegExp(r'^sb_publishable_[\w-]+$').hasMatch(key)) return true;
    final parts = key.split('.');
    if (parts.length != 3) return false;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      return payload is Map && payload['role'] == 'anon';
    } on FormatException {
      return false;
    }
  }

  /// Demo mode must be enabled explicitly and never works in release builds.
  static const demoMode = !kReleaseMode && bool.fromEnvironment('DEMO_MODE');
}
