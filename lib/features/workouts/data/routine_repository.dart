import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../data/db/app_database.dart';
import '../../exercises/data/exercise_repository.dart';
import '../domain/routine_plan.dart';
import '../domain/training_models.dart';

/// Ficha completa com seus treinos e exercícios.
class RoutineDetail {
  const RoutineDetail({required this.routine, required this.templates});
  final Routine routine;
  final List<TemplateDetail> templates;
}

class TemplateDetail {
  const TemplateDetail({required this.template, required this.exercises});
  final WorkoutTemplate template;
  final List<TemplateExercise> exercises;

  int get totalSets => exercises.fold(0, (s, e) => s + PlannedSet.listFromJson(e.setsJson).length);
}

class RoutineRepository {
  RoutineRepository(this._db, this._exercises);

  final AppDatabase _db;
  final ExerciseRepository _exercises;

  Value<DateTime> get _now => Value(nowUtc());

  Stream<List<Routine>> watchRoutines() => (_db.select(_db.routines)
        ..where((t) => t.deleted.equals(false))
        ..orderBy([(t) => OrderingTerm.asc(t.position), (t) => OrderingTerm.desc(t.updatedAt)]))
      .watch();

  /// Observa uma ficha com treinos e exercícios (reage a qualquer mudança).
  Stream<RoutineDetail?> watchDetail(String routineId) {
    final query = _db.select(_db.routines)..where((t) => t.id.equals(routineId));
    return query.watchSingleOrNull().asyncMap((routine) async {
      if (routine == null || routine.deleted) return null;
      return RoutineDetail(routine: routine, templates: await _templatesOf(routineId));
    });
  }

  /// Stream combinado que também reage a mudanças nos treinos/exercícios.
  Stream<List<RoutineDetail>> watchAllDetails() =>
      _db.watchTables([_db.routines, _db.workoutTemplates, _db.templateExercises], () async {
        final routines = await (_db.select(_db.routines)
              ..where((t) => t.deleted.equals(false))
              ..orderBy([(t) => OrderingTerm.asc(t.position), (t) => OrderingTerm.desc(t.updatedAt)]))
            .get();
        return [
          for (final r in routines) RoutineDetail(routine: r, templates: await _templatesOf(r.id)),
        ];
      });

  Future<List<TemplateDetail>> _templatesOf(String routineId) async {
    final templates = await (_db.select(_db.workoutTemplates)
          ..where((t) => t.routineId.equals(routineId) & t.deleted.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    return [
      for (final t in templates)
        TemplateDetail(
          template: t,
          exercises: await (_db.select(_db.templateExercises)
                ..where((e) => e.templateId.equals(t.id) & e.deleted.equals(false))
                ..orderBy([(e) => OrderingTerm.asc(e.position)]))
              .get(),
        ),
    ];
  }

  Future<TemplateDetail?> templateDetail(String templateId) async {
    final t = await (_db.select(_db.workoutTemplates)..where((x) => x.id.equals(templateId))).getSingleOrNull();
    if (t == null) return null;
    final ex = await (_db.select(_db.templateExercises)
          ..where((e) => e.templateId.equals(t.id) & e.deleted.equals(false))
          ..orderBy([(e) => OrderingTerm.asc(e.position)]))
        .get();
    return TemplateDetail(template: t, exercises: ex);
  }

  Future<String> createRoutine(String name, {String description = '', bool byAi = false}) async {
    final id = newId();
    final count = await _db.routines.count(where: (t) => t.deleted.equals(false)).getSingle();
    await _db.into(_db.routines).insert(RoutinesCompanion.insert(
          id: id,
          name: name.trim(),
          description: Value(description.trim()),
          position: Value(count),
          createdByAi: Value(byAi),
        ));
    return id;
  }

  Future<void> updateRoutine(String id, {String? name, String? description}) =>
      (_db.update(_db.routines)..where((t) => t.id.equals(id))).write(RoutinesCompanion(
        name: name == null ? const Value.absent() : Value(name.trim()),
        description: description == null ? const Value.absent() : Value(description.trim()),
        updatedAt: _now,
        dirty: const Value(true),
      ));

  Future<void> deleteRoutine(String id) async {
    await _db.transaction(() async {
      final templates = await (_db.select(_db.workoutTemplates)..where((t) => t.routineId.equals(id))).get();
      for (final t in templates) {
        await deleteTemplate(t.id);
      }
      await (_db.update(_db.routines)..where((t) => t.id.equals(id)))
          .write(RoutinesCompanion(deleted: const Value(true), updatedAt: _now, dirty: const Value(true)));
    });
  }

  Future<String> addTemplate(String routineId, String name) async {
    final id = newId();
    final count = await _db.workoutTemplates
        .count(where: (t) => t.routineId.equals(routineId) & t.deleted.equals(false))
        .getSingle();
    await _db.into(_db.workoutTemplates).insert(
          WorkoutTemplatesCompanion.insert(id: id, routineId: routineId, name: name.trim(), position: Value(count)),
        );
    await _touchRoutine(routineId);
    return id;
  }

  Future<void> renameTemplate(String id, String name) =>
      (_db.update(_db.workoutTemplates)..where((t) => t.id.equals(id)))
          .write(WorkoutTemplatesCompanion(name: Value(name.trim()), updatedAt: _now, dirty: const Value(true)));

  Future<void> deleteTemplate(String id) async {
    await (_db.update(_db.templateExercises)..where((t) => t.templateId.equals(id)))
        .write(TemplateExercisesCompanion(deleted: const Value(true), updatedAt: _now, dirty: const Value(true)));
    await (_db.update(_db.workoutTemplates)..where((t) => t.id.equals(id)))
        .write(WorkoutTemplatesCompanion(deleted: const Value(true), updatedAt: _now, dirty: const Value(true)));
  }

  Future<String> addExerciseToTemplate(String templateId, String exerciseId, {List<PlannedSet>? sets}) async {
    final id = newId();
    final count = await _db.templateExercises
        .count(where: (t) => t.templateId.equals(templateId) & t.deleted.equals(false))
        .getSingle();
    await _db.into(_db.templateExercises).insert(TemplateExercisesCompanion.insert(
          id: id,
          templateId: templateId,
          exerciseId: exerciseId,
          position: Value(count),
          setsJson: Value(PlannedSet.listToJson(sets ?? List.filled(3, const PlannedSet()))),
        ));
    return id;
  }

  Future<void> updateTemplateExercise(String id, {List<PlannedSet>? sets, String? notes, int? position}) =>
      (_db.update(_db.templateExercises)..where((t) => t.id.equals(id))).write(TemplateExercisesCompanion(
        setsJson: sets == null ? const Value.absent() : Value(PlannedSet.listToJson(sets)),
        notes: notes == null ? const Value.absent() : Value(notes),
        position: position == null ? const Value.absent() : Value(position),
        updatedAt: _now,
        dirty: const Value(true),
      ));

  Future<void> removeTemplateExercise(String id) => (_db.update(_db.templateExercises)..where((t) => t.id.equals(id)))
      .write(TemplateExercisesCompanion(deleted: const Value(true), updatedAt: _now, dirty: const Value(true)));

  Future<void> reorderTemplateExercises(List<String> orderedIds) async {
    await _db.transaction(() async {
      for (var i = 0; i < orderedIds.length; i++) {
        await updateTemplateExercise(orderedIds[i], position: i);
      }
    });
  }

  Future<void> _touchRoutine(String id) => (_db.update(_db.routines)..where((t) => t.id.equals(id)))
      .write(RoutinesCompanion(updatedAt: _now, dirty: const Value(true)));

  /// Salva uma ficha completa (ex.: gerada pelo Vulkan). Exercícios que não
  /// existem na biblioteca são criados como exercícios próprios.
  Future<String> savePlan(RoutinePlan plan, {bool byAi = true}) async {
    return _db.transaction(() async {
      final routineId = await createRoutine(plan.name, description: plan.description, byAi: byAi);
      for (final w in plan.workouts) {
        final templateId = await addTemplate(routineId, w.name);
        for (final e in w.exercises) {
          final match = await _exercises.bestMatch(e.name);
          final exerciseId = match?.id ??
              await _exercises.createCustom(name: e.name, muscle: e.muscleGuess, equipment: 'other');
          await addExerciseToTemplate(
            templateId,
            exerciseId,
            sets: List.generate(
              e.sets.clamp(1, 10),
              (_) => PlannedSet(reps: e.reps, rpe: e.rpe, restSeconds: e.restSeconds),
            ),
          );
        }
      }
      return routineId;
    });
  }
}

final routineRepositoryProvider = Provider<RoutineRepository>(
  (ref) => RoutineRepository(ref.watch(databaseProvider), ref.watch(exerciseRepositoryProvider)),
);

final routinesProvider = StreamProvider<List<RoutineDetail>>((ref) => ref.watch(routineRepositoryProvider).watchAllDetails());

final routineDetailProvider = StreamProvider.family<RoutineDetail?, String>(
  (ref, id) => ref.watch(routineRepositoryProvider).watchAllDetails().map(
        (list) => list.where((r) => r.routine.id == id).firstOrNull,
      ),
);
