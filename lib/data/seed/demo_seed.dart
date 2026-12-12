import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../../core/providers.dart';
import '../../features/workouts/domain/training_models.dart';
import '../db/app_database.dart';

/// Popula o banco com ~10 semanas de dados realistas para o Modo Demonstração.
/// Idempotente: só roda se ainda não houver sessões.
abstract final class DemoSeed {
  static Future<void> run(AppDatabase db, {DateTime? now}) async {
    final existing = await db.workoutSessions.count().getSingle();
    if (existing > 0) return;
    final today = now ?? DateTime.now();
    final rnd = math.Random(42);

    await db.into(db.profiles).insertOnConflictUpdate(ProfilesCompanion.insert(
          id: 'me',
          name: const Value('Atleta'),
          goal: const Value('hypertrophy'),
          dirty: const Value(false),
        ));

    // ---------------------------------------------------------------- Ficha PPL
    const plan = <String, List<(String, int, int, double, double)>>{
      // (exercício, séries, reps, carga inicial, incremento por semana)
      'Push — Peito, Ombro e Tríceps': [
        ('ex_supino_reto_barra', 4, 8, 70, 1.25),
        ('ex_supino_inclinado_halteres', 3, 10, 24, 0.5),
        ('ex_desenvolvimento_halteres', 3, 10, 20, 0.5),
        ('ex_elevacao_lateral', 4, 15, 9, 0.2),
        ('ex_triceps_corda', 3, 12, 25, 0.5),
      ],
      'Pull — Costas e Bíceps': [
        ('ex_levantamento_terra', 3, 5, 120, 2.5),
        ('ex_puxada_frontal', 4, 10, 60, 1),
        ('ex_remada_curvada', 3, 10, 60, 1.25),
        ('ex_face_pull', 3, 15, 20, 0.5),
        ('ex_rosca_direta_barra', 3, 10, 30, 0.5),
      ],
      'Legs — Pernas completas': [
        ('ex_agachamento_livre', 4, 6, 90, 2.5),
        ('ex_terra_romeno', 3, 8, 80, 1.25),
        ('ex_leg_press', 3, 12, 180, 5),
        ('ex_mesa_flexora', 3, 12, 40, 1),
        ('ex_panturrilha_em_pe', 4, 12, 80, 2),
      ],
    };

    final routineId = newId();
    await db.into(db.routines).insert(RoutinesCompanion.insert(
          id: routineId,
          name: 'Push Pull Legs',
          description: const Value('Hipertrofia · 6x por semana'),
          dirty: const Value(false),
        ));
    final templateIds = <String, String>{};
    var tPos = 0;
    for (final entry in plan.entries) {
      final tid = newId();
      templateIds[entry.key] = tid;
      await db.into(db.workoutTemplates).insert(WorkoutTemplatesCompanion.insert(
            id: tid,
            routineId: routineId,
            name: entry.key,
            position: Value(tPos++),
            dirty: const Value(false),
          ));
      var ePos = 0;
      for (final (ex, sets, reps, _, _) in entry.value) {
        await db.into(db.templateExercises).insert(TemplateExercisesCompanion.insert(
              id: newId(),
              templateId: tid,
              exerciseId: ex,
              position: Value(ePos++),
              setsJson: Value(PlannedSet.listToJson(List.filled(sets, PlannedSet(reps: reps, rpe: 8)))),
              dirty: const Value(false),
            ));
      }
    }

    final upperLower = newId();
    await db.into(db.routines).insert(RoutinesCompanion.insert(
          id: upperLower,
          name: 'Upper / Lower — Força',
          description: const Value('Força · 4x por semana'),
          position: const Value(1),
          dirty: const Value(false),
        ));
    for (final (i, name, exercises) in [
      (0, 'Upper — Superior', ['ex_supino_reto_barra', 'ex_remada_pendlay', 'ex_desenvolvimento_barra', 'ex_barra_fixa']),
      (1, 'Lower — Inferior', ['ex_agachamento_livre', 'ex_levantamento_terra', 'ex_bulgaro', 'ex_panturrilha_em_pe']),
    ]) {
      final tid = newId();
      await db.into(db.workoutTemplates).insert(WorkoutTemplatesCompanion.insert(
            id: tid, routineId: upperLower, name: name, position: Value(i), dirty: const Value(false)));
      for (var p = 0; p < exercises.length; p++) {
        await db.into(db.templateExercises).insert(TemplateExercisesCompanion.insert(
              id: newId(),
              templateId: tid,
              exerciseId: exercises[p],
              position: Value(p),
              setsJson: Value(PlannedSet.listToJson(List.filled(4, const PlannedSet(reps: 5, rpe: 8)))),
              dirty: const Value(false),
            ));
      }
    }

    // ---------------------------------------------------------------- Sessões
    const weeks = 10;
    final order = plan.keys.toList();
    var rotation = 0;
    for (var w = weeks - 1; w >= 0; w--) {
      // 4 treinos por semana (seg, ter, qui, sáb), exceto uma semana fraca.
      final weekStart = DateTime(today.year, today.month, today.day - today.weekday + 1 - 7 * w);
      final days = w == 6 ? [0, 3] : [0, 1, 3, 5];
      for (final d in days) {
        final date = DateTime(weekStart.year, weekStart.month, weekStart.day + d, 18, 30 + rnd.nextInt(30));
        if (date.isAfter(today)) continue;
        final name = order[rotation % order.length];
        rotation++;
        final sid = newId();
        final duration = Duration(minutes: 52 + rnd.nextInt(25));
        await db.into(db.workoutSessions).insert(WorkoutSessionsCompanion.insert(
              id: sid,
              templateId: Value(templateIds[name]),
              name: name,
              startedAt: date.toUtc(),
              endedAt: Value(date.add(duration).toUtc()),
              dirty: const Value(false),
            ));
        final progressWeeks = weeks - 1 - w;
        var order0 = 0;
        for (final (ex, sets, reps, base, inc) in plan[name]!) {
          final weight = _round(base + inc * progressWeeks * (0.85 + rnd.nextDouble() * 0.3), 1.25);
          for (var s = 0; s < sets; s++) {
            final r = math.max(1, reps + (s == sets - 1 ? -1 : 0) + (rnd.nextInt(3) - 1));
            await db.into(db.sessionSets).insert(SessionSetsCompanion.insert(
                  id: newId(),
                  sessionId: sid,
                  exerciseId: ex,
                  exerciseOrder: Value(order0),
                  setIndex: Value(s),
                  weight: Value(weight),
                  reps: Value(r),
                  rpe: Value(s == sets - 1 ? 9 : 8),
                  done: const Value(true),
                  completedAt: Value(date.add(Duration(minutes: 4 * (order0 * sets + s))).toUtc()),
                  dirty: const Value(false),
                ));
          }
          order0++;
        }
      }
    }

    // ---------------------------------------------------------------- Medidas
    for (var w = 10; w >= 0; w--) {
      final date = DateTime(today.year, today.month, today.day - 7 * w, 8);
      final t = (10 - w) / 10;
      await db.into(db.bodyMeasurements).insert(BodyMeasurementsCompanion.insert(
            id: newId(),
            date: date.toUtc(),
            weight: Value(_round(84.6 - 3.4 * t + (rnd.nextDouble() - 0.5) * 0.6, 0.1)),
            bodyFat: Value(_round(19.5 - 3.1 * t + (rnd.nextDouble() - 0.5) * 0.4, 0.1)),
            waist: Value(_round(88 - 4 * t, 0.5)),
            chest: Value(_round(102 + 1.5 * t, 0.5)),
            arm: Value(_round(37 + 1.2 * t, 0.1)),
            thigh: Value(_round(58 + 1 * t, 0.5)),
            dirty: const Value(false),
          ));
    }

    // ---------------------------------------------------------------- Nutrição (hoje)
    for (final (label, kcal, p, c, f, water, hour) in [
      ('Café da manhã', 520, 38, 55, 14, 500, 8),
      ('Almoço', 780, 52, 85, 22, 700, 12),
      ('Pré-treino', 340, 30, 40, 6, 600, 16),
    ]) {
      await db.into(db.nutritionLogs).insert(NutritionLogsCompanion.insert(
            id: newId(),
            date: DateTime(today.year, today.month, today.day, hour).toUtc(),
            label: Value(label),
            kcal: Value(kcal),
            protein: Value(p),
            carbs: Value(c),
            fat: Value(f),
            waterMl: Value(water),
            dirty: const Value(false),
          ));
    }
  }

  static double _round(double v, double step) => (v / step).round() * step;
}
