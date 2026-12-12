import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../data/db/app_database.dart';
import '../features/auth/data/auth_repository.dart';

/// Dependências criadas no bootstrap (main.dart) e injetadas via override.
final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError('override no bootstrap'));

final sharedPreferencesProvider =
    Provider<SharedPreferences>((ref) => throw UnimplementedError('override no bootstrap'));

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => throw UnimplementedError('override no bootstrap'));

/// Cliente Supabase; nulo no Modo Demonstração.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) => null);

const _uuid = Uuid();

String newId() => _uuid.v4();

DateTime nowUtc() => DateTime.now().toUtc();
