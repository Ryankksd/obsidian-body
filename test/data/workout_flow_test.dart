import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian_body/data/db/app_database.dart';
import 'package:obsidian_body/features/exercises/data/exercise_repository.dart';
import 'package:obsidian_body/features/settings/data/data_portability.dart';
import 'package:obsidian_body/features/workouts/data/routine_repository.dart';
import 'package:obsidian_body/features/workouts/data/session_repository.dart';
import 'package:obsidian_body/features/workouts/domain/training_math.dart';

const bench = 'ex_supino_reto_barra';

void main() {
  late AppDatabase db;
  late SessionRepository sessions;

  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    sessions = SessionRepository(db, RoutineRepository(db, ExerciseRepository(db)));
  });
  tearDown(() => db.close());

  Future<SessionView> view(String id) async => (await sessions.watchSession(id).first)!;

  Future<String> logWorkout(List<(double, int)> sets) async {
    final id = await sessions.start(name: 'Push');
    await sessions.addExercise(id, bench, sets: sets.length);
    var v = await view(id);
    for (var i = 0; i < sets.length; i++) {
      await sessions.updateSet(v.blocks.single.sets[i].id, weight: sets[i].$1, reps: sets[i].$2);
    }
    v = await view(id);
    for (final s in v.blocks.single.sets) {
      await sessions.toggleDone(s, defaultRest: 90);
    }
    await sessions.finish(id);
    return id;
  }

  test('biblioteca de exercícios é semeada (150+)', () async {
    final count = await db.customSelect('SELECT COUNT(*) AS c FROM exercises').getSingle();
    expect(count.read<int>('c'), greaterThanOrEqualTo(150));
  });

  test('treino completo: volume, histórico e última carga sugerida', () async {
    await logWorkout([(80, 10), (80, 8)]);
    final history = await sessions.history();
    expect(history, hasLength(1));
    expect(history.single.volume, 80 * 10 + 80 * 8);

    // Próximo treino já vem com as cargas da última vez.
    final next = await sessions.start(name: 'Push 2');
    await sessions.addExercise(next, bench, sets: 2);
    final v = await view(next);
    expect(v.blocks.single.sets.map((s) => s.weight), [80, 80]);
  });

  test('séries não concluídas são descartadas ao finalizar', () async {
    final id = await sessions.start();
    await sessions.addExercise(id, bench, sets: 3);
    final v = await view(id);
    await sessions.updateSet(v.blocks.single.sets.first.id, weight: 60, reps: 10);
    await sessions.toggleDone((await view(id)).blocks.single.sets.first, defaultRest: 90);
    await sessions.finish(id);
    final done = (await sessions.history()).single;
    expect(done.totalSets, 1);
  });

  test('PR detectado contra sessões anteriores, sem repetir na mesma sessão', () async {
    await logWorkout([(80, 8)]);
    final id = await sessions.start();
    await sessions.addExercise(id, bench, sets: 2);
    var v = await view(id);
    await sessions.updateSet(v.blocks.single.sets[0].id, weight: 85, reps: 8);
    await sessions.updateSet(v.blocks.single.sets[1].id, weight: 85, reps: 8);
    v = await view(id);
    final first = await sessions.toggleDone(v.blocks.single.sets[0], defaultRest: 120);
    expect(first.prs, contains(PrType.weight));
    expect(first.restSeconds, 120);
    final second = await sessions.toggleDone((await view(id)).blocks.single.sets[1], defaultRest: 120);
    expect(second.prs, isEmpty, reason: 'mesma marca na mesma sessão não é novo PR');
  });

  test('só existe um treino ativo por vez', () async {
    final a = await sessions.start();
    final b = await sessions.start();
    expect(b, a);
  });

  test('backup JSON: exporta e reimporta em outro aparelho', () async {
    await logWorkout([(100, 5)]);
    final json = await DataPortability(db).exportJson();
    expect(json, contains('"app": "Obsidian Body"'));

    final other = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(other.close);
    final imported = await DataPortability(other).importJson(json);
    expect(imported, greaterThan(0));
    final otherSessions = SessionRepository(other, RoutineRepository(other, ExerciseRepository(other)));
    final history = await otherSessions.history();
    expect(history.single.volume, 500);
  });

  test('importar arquivo estranho falha com mensagem clara', () async {
    expect(() => DataPortability(db).importJson('{"foo":1}'), throwsFormatException);
  });

  test('CSV das séries', () async {
    await logWorkout([(100, 5)]);
    final csv = await DataPortability(db).exportSetsCsv();
    final lines = csv.trim().split('\n');
    expect(lines.first, startsWith('data;treino;exercicio'));
    expect(lines[1], contains('Supino reto com barra'));
    expect(lines[1], contains(';100;5;'));
  });
}
