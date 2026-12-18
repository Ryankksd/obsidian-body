import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:obsidian_body/app.dart';
import 'package:obsidian_body/core/providers.dart';
import 'package:obsidian_body/data/db/app_database.dart';
import 'package:obsidian_body/data/seed/demo_seed.dart';
import 'package:obsidian_body/features/auth/data/auth_repository.dart';
import 'package:obsidian_body/features/auth/domain/session_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Repositório de auth falso: começa deslogado e registra as chamadas.
class FakeAuthRepository implements AuthRepository {
  final _events = StreamController<AuthEvent>.broadcast();
  AppUser? _user;
  bool _remember = true;
  final calls = <String>[];

  @override
  bool get isDemo => false;
  @override
  AppUser? get currentUser => _user;
  @override
  bool get hasSession => _user != null;
  @override
  bool get rememberMe => _remember;
  @override
  String? get accessToken => _user == null ? null : 'token';
  @override
  Stream<AuthEvent> get events => _events.stream;

  @override
  Future<void> setRememberMe(bool value) async {
    _remember = value;
    calls.add('remember:$value');
  }

  @override
  Future<void> signInWithEmail({required String email, required String password}) async {
    calls.add('email:$email');
    _user = AppUser(id: 'u1', email: email, name: 'Teste');
    _events.add(SignedIn(_user!));
  }

  @override
  Future<void> signInWithGoogle() async => calls.add('google');
  @override
  Future<bool> signUp({required String name, required String email, required String password}) async => true;
  @override
  Future<void> resendConfirmation(String email) async {}
  @override
  Future<void> sendPasswordReset(String email) async => calls.add('reset:$email');
  @override
  Future<void> verifyRecoveryCode({required String email, required String code}) async {}
  @override
  Future<void> waitForRecoveryLink() async {}
  @override
  Future<void> cancelRecoveryLink() async {}
  @override
  Future<void> updatePassword(String newPassword) async {}
  @override
  Future<void> updateName(String name) async {}
  @override
  Future<void> signOut({bool allDevices = false}) async {
    calls.add('signOut:$allDevices');
    _user = null;
    _events.add(const SignedOut(LogoutReason.userRequested));
  }

  @override
  Future<void> deleteAccount() async {}
}


/// Envolve o app inteiro (usado para capturar screenshots).
final appBoundaryKey = GlobalKey();

enum TestScreen {
  phone(Size(390, 844)),
  smallPhone(Size(360, 760)),
  desktop(Size(1440, 900));

  const TestScreen(this.size);
  final Size size;
}

class AppHarness {
  AppHarness(this.db, this.auth);
  final AppDatabase db;
  final AuthRepository auth;
}

/// Sobe o app completo com banco em memória.
/// [demo]: usa o Modo Demonstração com dados de exemplo; senão, auth falso deslogado.
Future<AppHarness> pumpApp(
  WidgetTester tester, {
  bool demo = true,
  AuthRepository? auth,
  TestScreen screen = TestScreen.phone,
  Map<String, Object> prefs = const {'tour_offered': true},
}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  tester.view.physicalSize = screen.size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(prefs);
  await initializeDateFormatting('pt_BR');
  Intl.defaultLocale = 'pt_BR';
  final sharedPrefs = await SharedPreferences.getInstance();
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final repo = auth ?? (demo ? DemoAuthRepository() : FakeAuthRepository());
  if (demo) await tester.runAsync(() => DemoSeed.run(db));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
        authRepositoryProvider.overrideWithValue(repo),
        supabaseClientProvider.overrideWithValue(null),
      ],
      child: RepaintBoundary(key: appBoundaryKey, child: const ObsidianApp()),
    ),
  );
  await settle(tester);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(db.close);
  });
  return AppHarness(db, repo);
}

/// Avança o tempo deixando consultas do Drift (assíncronas reais) completarem.
/// Não usa pumpAndSettle porque há animações em loop (brasa pulsando, timer).
Future<void> settle(WidgetTester tester, {int rounds = 6}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 300));
  }
}
