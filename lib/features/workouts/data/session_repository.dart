import 'package:collection/collection.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../data/db/app_database.dart';
import '../domain/training_math.dart';
import '../domain/training_models.dart';
import 'routine_repository.dart';

/// Bloco de um exercício dentro de uma sessão.
class ExerciseBlock {
  const ExerciseBlock({required this.exerciseId, required this.order, required this.sets});
  final String exerciseId;
  final int order;
  final List<SessionSet> sets;

  int get doneCount => sets.where((s) => s.done).length;
}

class SessionView {
  const SessionView({required this.session, required this.blocks});
  final WorkoutSession session;
  final List<ExerciseBlock> blocks;

  Iterable<SessionSet> get allSets => blocks.expand((b) => b.sets);
  int get doneSets => allSets.where((s) => s.done).length;
  int get totalSets => allSets.length;

  double get volume => TrainingMath.volume(allSets.where((s) => s.done).map(toLogged));

  Duration get duration => (session.endedAt ?? DateTime.now().toUtc()).difference(session.startedAt);

  static LoggedSet toLogged(SessionSet s) => LoggedSet(
        exerciseId: s.exerciseId,
        weight: s.weight,
        reps: s.reps,
        date: s.completedAt ?? s.updatedAt,
        type: SetType.fromKey(s.setType),
        sessionId: s.sessionId,
      );
}

/// Resultado de concluir uma série.
class SetCompletion {
  const SetCompletion({required this.prs, required this.restSeconds});
  final Set<PrType> prs;
  final int restSeconds;
}

class SessionRepository {
  SessionRepository(this._db, this._routines);

  final AppDatabase _db;
  final RoutineRepository _routines;

  Value<DateTime> get _now => Value(nowUtc());

  // ------------------------------------------------------------------ Leitura

  Stream<SessionView?> watchActive() => _db.watchTables([_db.workoutSessions, _db.sessionSets], () async {
        final session = await (_db.select(_db.workoutSessions)
              ..where((t) => t.endedAt.isNull() & t.deleted.equals(false))
              ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
              ..limit(1))
            .getSingleOrNull();
        return session == null ? null : _view(session);
      });

  Stream<SessionView?> watchSession(String id) => _db.watchTables([_db.workoutSessions, _db.sessionSets], () async {
        final session = await (_db.select(_db.workoutSessions)..where((t) => t.id.equals(id))).getSingleOrNull();
        return session == null || session.deleted ? null : _view(session);
      });

  Future<SessionView> _view(WorkoutSession session) async {
    final sets = await (_db.select(_db.sessionSets)
          ..where((t) => t.sessionId.equals(session.id) & t.deleted.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.exerciseOrder), (t) => OrderingTerm.asc(t.setIndex)]))
        .get();
    return SessionView(session: session, blocks: groupBlocks(sets));
  }

  static List<ExerciseBlock> groupBlocks(List<SessionSet> sets) {
    final grouped = groupBy(sets, (SessionSet s) => (s.exerciseOrder, s.exerciseId));
    final blocks = grouped.entries
        .map((e) => ExerciseBlock(exerciseId: e.key.$2, order: e.key.$1, sets: e.value))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return blocks;
  }

  /// Sessões concluídas, mais recentes primeiro.
  Stream<List<SessionView>> watchHistory() => _db.watchTables([_db.workoutSessions, _db.sessionSets], history);

  Future<List<SessionView>> history() async {
    final sessions = await (_db.select(_db.workoutSessions)
          ..where((t) => t.endedAt.isNotNull() & t.deleted.equals(false))
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)]))
        .get();
    if (sessions.isEmpty) return const [];
    final sets = await (_db.select(_db.sessionSets)
          ..where((t) => t.deleted.equals(false) & t.done.equals(true))
          ..orderBy([(t) => OrderingTerm.asc(t.exerciseOrder), (t) => OrderingTerm.asc(t.setIndex)]))
        .get();
    final bySession = groupBy(sets, (SessionSet s) => s.sessionId);
    return [
      for (final s in sessions) SessionView(session: s, blocks: groupBlocks(bySession[s.id] ?? const [])),
    ];
  }

  /// Todas as séries concluídas de sessões finalizadas (para estatísticas).
  Future<List<LoggedSet>> allLoggedSets() async {
    final rows = await _db.customSelect(
      'SELECT s.exercise_id, s.weight, s.reps, s.set_type, s.session_id, w.started_at '
      'FROM session_sets s JOIN workout_sessions w ON w.id = s.session_id '
      'WHERE s.deleted = 0 AND s.done = 1 AND w.deleted = 0 AND w.ended_at IS NOT NULL '
      'ORDER BY w.started_at ASC',
      readsFrom: {_db.sessionSets, _db.workoutSessions},
    ).get();
    return [
      for (final r in rows)
        LoggedSet(
          exerciseId: r.read<String>('exercise_id'),
          weight: r.read<double>('weight'),
          reps: r.read<int>('reps'),
          type: SetType.fromKey(r.read<String>('set_type')),
          sessionId: r.read<String>('session_id'),
          date: DateTime.parse(r.read<String>('started_at')).toLocal(),
        ),
    ];
  }

  /// Séries da última sessão finalizada que contém o exercício.
  Future<List<SessionSet>> lastPerformance(String exerciseId, {String? excludeSessionId}) async {
    final rows = await _db.customSelect(
      'SELECT s.session_id FROM session_sets s JOIN workout_sessions w ON w.id = s.session_id '
      'WHERE s.exercise_id = ? AND s.done = 1 AND s.deleted = 0 AND w.deleted = 0 '
      'AND w.ended_at IS NOT NULL AND w.id != ? ORDER BY w.started_at DESC LIMIT 1',
      variables: [Variable.withString(exerciseId), Variable.withString(excludeSessionId ?? '')],
      readsFrom: {_db.sessionSets, _db.workoutSessions},
    ).getSingleOrNull();
    if (rows == null) return const [];
    final sessionId = rows.read<String>('session_id');
    return (_db.select(_db.sessionSets)
          ..where((t) =>
              t.sessionId.equals(sessionId) &
              t.exerciseId.equals(exerciseId) &
              t.done.equals(true) &
              t.deleted.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.setIndex)]))
        .get();
  }

  Future<List<LoggedSet>> exerciseHistory(String exerciseId, {String? excludeSessionId}) async {
    final all = await allLoggedSets();
    return all.where((s) => s.exerciseId == exerciseId && s.sessionId != excludeSessionId).toList();
  }

  // ------------------------------------------------------------------ Escrita

  Future<String> start({String? templateId, String? name}) async {
    final existing = await (_db.select(_db.workoutSessions)
          ..where((t) => t.endedAt.isNull() & t.deleted.equals(false))
          ..limit(1))
        .getSingleOrNull();
    if (existing != null) return existing.id;

    final id = newId();
    TemplateDetail? template;
    if (templateId != null) template = await _routines.templateDetail(templateId);

    await _db.transaction(() async {
      await _db.into(_db.workoutSessions).insert(WorkoutSessionsCompanion.insert(
            id: id,
            templateId: Value(templateId),
            name: name ?? template?.template.name ?? 'Treino livre',
            startedAt: nowUtc(),
          ));
      if (template != null) {
        for (var order = 0; order < template.exercises.length; order++) {
          final te = template.exercises[order];
          final planned = PlannedSet.listFromJson(te.setsJson);
          final last = await lastPerformance(te.exerciseId);
          for (var i = 0; i < planned.length; i++) {
            final p = planned[i];
            final prev = i < last.length ? last[i] : last.lastOrNull;
            await _insertSet(
              sessionId: id,
              exerciseId: te.exerciseId,
              order: order,
              index: i,
              type: p.type,
              weight: p.weight > 0 ? p.weight : (prev?.weight ?? 0),
              reps: p.reps,
              rpe: p.rpe,
              rir: p.rir,
            );
          }
        }
      }
    });
    return id;
  }

  Future<void> _insertSet({
    required String sessionId,
    required String exerciseId,
    required int order,
    required int index,
    SetType type = SetType.normal,
    double weight = 0,
    int reps = 0,
    double? rpe,
    int? rir,
  }) =>
      _db.into(_db.sessionSets).insert(SessionSetsCompanion.insert(
            id: newId(),
            sessionId: sessionId,
            exerciseId: exerciseId,
            exerciseOrder: Value(order),
            setIndex: Value(index),
            setType: Value(type.key),
            weight: Value(weight),
            reps: Value(reps),
            rpe: Value(rpe),
            rir: Value(rir),
          ));

  Future<void> addExercise(String sessionId, String exerciseId, {int sets = 3}) async {
    final maxOrder = await _db.customSelect(
      'SELECT COALESCE(MAX(exercise_order), -1) AS m FROM session_sets WHERE session_id = ? AND deleted = 0',
      variables: [Variable.withString(sessionId)],
    ).getSingle();
    final order = maxOrder.read<int>('m') + 1;
    final last = await lastPerformance(exerciseId, excludeSessionId: sessionId);
    await _db.transaction(() async {
      for (var i = 0; i < sets; i++) {
        final prev = i < last.length ? last[i] : last.lastOrNull;
        await _insertSet(
          sessionId: sessionId,
          exerciseId: exerciseId,
          order: order,
          index: i,
          weight: prev?.weight ?? 0,
          reps: prev?.reps ?? 10,
        );
      }
    });
  }

  Future<void> addSet(String sessionId, ExerciseBlock block) async {
    final last = block.sets.lastOrNull;
    await _insertSet(
      sessionId: sessionId,
      exerciseId: block.exerciseId,
      order: block.order,
      index: (last?.setIndex ?? -1) + 1,
      type: last == null ? SetType.normal : SetType.fromKey(last.setType),
      weight: last?.weight ?? 0,
      reps: last?.reps ?? 10,
    );
  }

  Future<void> updateSet(
    String setId, {
    double? weight,
    int? reps,
    SetType? type,
    double? rpe,
    int? rir,
    bool clearRpe = false,
    bool clearRir = false,
  }) =>
      (_db.update(_db.sessionSets)..where((t) => t.id.equals(setId))).write(SessionSetsCompanion(
        weight: weight == null ? const Value.absent() : Value(weight),
        reps: reps == null ? const Value.absent() : Value(reps),
        setType: type == null ? const Value.absent() : Value(type.key),
        rpe: clearRpe ? const Value(null) : (rpe == null ? const Value.absent() : Value(rpe)),
        rir: clearRir ? const Value(null) : (rir == null ? const Value.absent() : Value(rir)),
        updatedAt: _now,
        dirty: const Value(true),
      ));

  /// Marca/desmarca uma série. Ao concluir, detecta PRs contra o histórico.
  Future<SetCompletion> toggleDone(SessionSet set, {required int defaultRest}) async {
    final nowDone = !set.done;
    await (_db.update(_db.sessionSets)..where((t) => t.id.equals(set.id))).write(SessionSetsCompanion(
      done: Value(nowDone),
      completedAt: Value(nowDone ? nowUtc() : null),
      updatedAt: _now,
      dirty: const Value(true),
    ));
    if (!nowDone) return SetCompletion(prs: const {}, restSeconds: 0);

    final history = await exerciseHistory(set.exerciseId, excludeSessionId: set.sessionId);
    // Inclui séries já concluídas nesta sessão (para não repetir o mesmo PR).
    final sameSession = await (_db.select(_db.sessionSets)
          ..where((t) =>
              t.sessionId.equals(set.sessionId) &
              t.exerciseId.equals(set.exerciseId) &
              t.done.equals(true) &
              t.deleted.equals(false) &
              t.id.equals(set.id).not()))
        .get();
    final candidate = SessionView.toLogged(set);
    final prs = TrainingMath.detectPrs(candidate, [...history, ...sameSession.map(SessionView.toLogged)]);
    return SetCompletion(prs: prs, restSeconds: defaultRest);
  }

  Future<void> removeSet(String setId) => (_db.update(_db.sessionSets)..where((t) => t.id.equals(setId)))
      .write(SessionSetsCompanion(deleted: const Value(true), updatedAt: _now, dirty: const Value(true)));

  Future<void> removeExercise(String sessionId, ExerciseBlock block) =>
      (_db.update(_db.sessionSets)
            ..where((t) =>
                t.sessionId.equals(sessionId) &
                t.exerciseId.equals(block.exerciseId) &
                t.exerciseOrder.equals(block.order)))
          .write(SessionSetsCompanion(deleted: const Value(true), updatedAt: _now, dirty: const Value(true)));

  Future<void> updateNotes(String sessionId, String notes) =>
      (_db.update(_db.workoutSessions)..where((t) => t.id.equals(sessionId)))
          .write(WorkoutSessionsCompanion(notes: Value(notes), updatedAt: _now, dirty: const Value(true)));

  Future<void> rename(String sessionId, String name) =>
      (_db.update(_db.workoutSessions)..where((t) => t.id.equals(sessionId)))
          .write(WorkoutSessionsCompanion(name: Value(name), updatedAt: _now, dirty: const Value(true)));

  /// Finaliza: séries não concluídas são descartadas.
  Future<void> finish(String sessionId) async {
    await _db.transaction(() async {
      await (_db.update(_db.sessionSets)..where((t) => t.sessionId.equals(sessionId) & t.done.equals(false)))
          .write(SessionSetsCompanion(deleted: const Value(true), updatedAt: _now, dirty: const Value(true)));
      await (_db.update(_db.workoutSessions)..where((t) => t.id.equals(sessionId)))
          .write(WorkoutSessionsCompanion(endedAt: _now, updatedAt: _now, dirty: const Value(true)));
    });
  }

  Future<void> discard(String sessionId) async {
    await _db.transaction(() async {
      await (_db.update(_db.sessionSets)..where((t) => t.sessionId.equals(sessionId)))
          .write(SessionSetsCompanion(deleted: const Value(true), updatedAt: _now, dirty: const Value(true)));
      await (_db.update(_db.workoutSessions)..where((t) => t.id.equals(sessionId)))
          .write(WorkoutSessionsCompanion(deleted: const Value(true), updatedAt: _now, dirty: const Value(true)));
    });
  }

  Future<void> deleteSession(String sessionId) => discard(sessionId);
}

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => SessionRepository(ref.watch(databaseProvider), ref.watch(routineRepositoryProvider)),
);

final sessionHistoryProvider = StreamProvider<List<SessionView>>(
  (ref) => ref.watch(sessionRepositoryProvider).watchHistory(),
);

final allLoggedSetsProvider = FutureProvider<List<LoggedSet>>((ref) {
  ref.watch(sessionHistoryProvider);
  return ref.watch(sessionRepositoryProvider).allLoggedSets();
});
