import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian_body/data/db/app_database.dart';
import 'package:obsidian_body/data/seed/demo_seed.dart';
import 'package:obsidian_body/data/sync/sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dados do Modo Demonstração nunca podem ir para uma conta real.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await DemoSeed.run(db);
  });
  tearDown(() => db.close());

  Future<int> sessions() => db.workoutSessions.count().getSingle();

  test('apaga dados marcados como demo', () async {
    SharedPreferences.setMockInitialValues({kLocalOwnerKey: kDemoOwner, 'sync_last_x': 'a'});
    final prefs = await SharedPreferences.getInstance();
    expect(await sessions(), greaterThan(0));
    await discardDemoData(db, prefs, loggedIn: false);
    expect(await sessions(), 0);
    expect(prefs.getString(kLocalOwnerKey), isNull);
    expect(prefs.getKeys().where((k) => k.startsWith('sync_')), isEmpty);
    expect(await db.exercises.count().getSingle(), greaterThan(100), reason: 'catálogo fica');
  });

  test('apaga dados sem dono de instalações antigas (só demo existia)', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await discardDemoData(db, prefs, loggedIn: false);
    expect(await sessions(), 0);
  });

  test('não toca nos dados de um usuário real', () async {
    SharedPreferences.setMockInitialValues({kLocalOwnerKey: 'user-123'});
    final prefs = await SharedPreferences.getInstance();
    await discardDemoData(db, prefs, loggedIn: true);
    expect(await sessions(), greaterThan(0));
    expect(prefs.getString(kLocalOwnerKey), 'user-123');
  });

  test('não apaga dados sem dono de quem já está logado', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await discardDemoData(db, prefs, loggedIn: true);
    expect(await sessions(), greaterThan(0));
  });
}
