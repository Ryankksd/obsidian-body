import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'core/providers.dart';
import 'core/services/notification_service.dart';
import 'data/db/app_database.dart';
import 'data/seed/demo_seed.dart';
import 'data/sync/sync_service.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/key_value_store.dart';
import 'features/auth/data/secure_session_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  Intl.defaultLocale = 'pt_BR';

  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase();

  AuthRepository auth;
  SupabaseClient? client;

  if (Env.isSupabaseConfigured) {
    // Sessão no armazenamento seguro do sistema (Keystore / DPAPI),
    // respeitando "Manter conectado". O refresh do token é automático.
    final storage = SecureSessionStorage(SecureKeyValueStore());
    await storage.initialize();
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: storage,
        autoRefreshToken: true,
        detectSessionInUri: true,
      ),
    );
    client = Supabase.instance.client;
    auth = SupabaseAuthRepository(client, storage);
    await discardDemoData(db, prefs, loggedIn: client.auth.currentUser != null);
  } else {
    auth = DemoAuthRepository();
    await DemoSeed.run(db);
    await prefs.setString(kLocalOwnerKey, kDemoOwner);
  }

  unawaited(NotificationService.instance.init());

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(auth),
        supabaseClientProvider.overrideWithValue(client),
      ],
      child: const ObsidianApp(),
    ),
  );
}
