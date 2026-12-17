import 'dart:convert';

import 'package:flutter/foundation.dart';

abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_KEY');
  static const backend = String.fromEnvironment(
    'SUPABASE_MODE',
    defaultValue: 'local',
  );
  static bool get hasSupabase =>
      !demoMode &&
      allowsBackend(
        mode: backend,
        url: supabaseUrl,
        key: supabaseKey,
        release: kReleaseMode,
      );

  /// `local` only reaches a Supabase stack on this machine and never in a
  /// release build. `remote` must be chosen explicitly, and only reaches a
  /// hosted project over HTTPS (`<ref>.supabase.co`), in any build mode.
  /// Both accept only a public (publishable or anon) key.
  static bool allowsBackend({
    required String mode,
    required String url,
    required String key,
    required bool release,
  }) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !isPublicKey(key)) {
      return false;
    }
    return switch (mode) {
      'local' =>
        !release &&
            {'http', 'https'}.contains(uri.scheme) &&
            {'127.0.0.1', 'localhost', '10.0.2.2', '::1'}.contains(uri.host),
      'remote' =>
        uri.scheme == 'https' &&
            !uri.hasPort &&
            RegExp(r'^[a-z0-9]{20}\.supabase\.co$').hasMatch(uri.host),
      _ => false,
    };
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
