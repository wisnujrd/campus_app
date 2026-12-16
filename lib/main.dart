import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'shared/providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.hasSupabase) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseKey,
    );
  }
  // Restore before the first frame so a stored session opens on its page
  // instead of flashing the login page.
  final container = ProviderContainer();
  await container.read(sessionProvider.notifier).restore();
  runApp(
    UncontrolledProviderScope(container: container, child: const CampusApp()),
  );
}
