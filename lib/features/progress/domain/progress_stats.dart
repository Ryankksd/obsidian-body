import 'dart:math' as math;

import 'package:collection/collection.dart';

import '../../workouts/domain/training_math.dart';
import '../../workouts/domain/training_models.dart';

typedef MuscleInfo = ({String muscle, List<String> secondary});

/// Ponto de evolução de um exercício numa sessão.
class ExercisePoint {
  const ExercisePoint({required this.date, required this.maxWeight, required this.bestE1rm, required this.volume, required this.bestReps});
  final DateTime date;
  final double maxWeight;
  final double bestE1rm;
  final double volume;
  final int bestReps;
}

/// Evento de PR no histórico (quando a série foi feita, bateu o recorde).
class PrEvent {
  const PrEvent({required this.exerciseId, required this.date, required this.weight, required this.reps, required this.types});
  final String exerciseId;
  final DateTime date;
  final double weight;
  final int reps;
  final Set<PrType> types;

  double get e1rm => TrainingMath.estimateOneRepMax(weight, reps);
}

class WeekVolume {
  const WeekVolume(this.weekStart, this.volume, this.workouts);
  final DateTime weekStart;
  final double volume;
  final int workouts;
}

class ProgressStats {
  const ProgressStats({
    required this.totalWorkouts,
    required this.workoutsThisWeek,
    required this.weeklyStreak,
    required this.dailyStreak,
    required this.totalVolume,
    required this.weeks,
    required this.setsByMuscleThisWeek,
    required this.muscleHeat,
    required this.prEvents,
    required this.bestByExercise,
    required this.workoutDays,
    required this.totalSets,
  });

  final int totalWorkouts;
  final int workoutsThisWeek;
  final int weeklyStreak;
  final int dailyStreak;
  final double totalVolume;
  final List<WeekVolume> weeks;
  final Map<String, double> setsByMuscleThisWeek;

  /// 0..1 por músculo (últimos 7 dias) para o mapa de calor.
  final Map<String, double> muscleHeat;
  final List<PrEvent> prEvents;
  final Map<String, PersonalBests> bestByExercise;
  final Set<DateTime> workoutDays;
  final int totalSets;

  static const empty = ProgressStats(
    totalWorkouts: 0,
    workoutsThisWeek: 0,
    weeklyStreak: 0,
    dailyStreak: 0,
    totalVolume: 0,
    weeks: [],
    setsByMuscleThisWeek: {},
    muscleHeat: {},
    prEvents: [],
    bestByExercise: {},
    workoutDays: {},
    totalSets: 0,
  );

  /// Calcula tudo a partir das séries concluídas (ordem cronológica).
  static ProgressStats compute({
    required List<LoggedSet> sets,
    required Map<String, MuscleInfo> muscles,
    required List<DateTime> sessionDates,
    required DateTime now,
    int weeksBack = 8,
  }) {
    final valid = sets.where((s) => s.type.countsForStats).toList()..sort((a, b) => a.date.compareTo(b.date));
    final weekStart = TrainingMath.startOfWeek(now);
    final days = sessionDates.map(TrainingMath.dateOnly).toSet();

    // Volume semanal
    final weeks = <WeekVolume>[];
    for (var i = weeksBack - 1; i >= 0; i--) {
      final start = DateTime(weekStart.year, weekStart.month, weekStart.day - 7 * i);
      final end = DateTime(start.year, start.month, start.day + 7);
      final inWeek = valid.where((s) => !s.date.isBefore(start) && s.date.isBefore(end));
      final workouts = sessionDates.where((d) => !d.isBefore(start) && d.isBefore(end)).length;
      weeks.add(WeekVolume(start, TrainingMath.volume(inWeek), workouts));
    }

    final thisWeek = valid.where((s) => !s.date.isBefore(weekStart));
    final setsByMuscle = TrainingMath.weeklySetsByMuscle(thisWeek, muscles);

    final last7 = valid.where((s) => s.date.isAfter(now.subtract(const Duration(days: 7))));
    final heatRaw = TrainingMath.weeklySetsByMuscle(last7, muscles);
    // 20 séries/semana ≈ calor máximo (faixa alta de volume para hipertrofia).
    final heat = {for (final e in heatRaw.entries) e.key: math.min(1.0, e.value / 20)};

    // PRs cronológicos
    final events = <PrEvent>[];
    final history = <String, List<LoggedSet>>{};
    for (final s in valid) {
      final prev = history.putIfAbsent(s.exerciseId, () => []);
      final prs = TrainingMath.detectPrs(s, prev);
      if (prs.isNotEmpty) {
        events.add(PrEvent(exerciseId: s.exerciseId, date: s.date, weight: s.weight, reps: s.reps, types: prs));
      }
      prev.add(s);
    }

    final bests = {for (final e in history.entries) e.key: TrainingMath.bests(e.value)};

    return ProgressStats(
      totalWorkouts: sessionDates.length,
      workoutsThisWeek: sessionDates.where((d) => !d.isBefore(weekStart)).length,
      weeklyStreak: TrainingMath.weeklyStreak(sessionDates, now),
      dailyStreak: TrainingMath.dailyStreak(sessionDates, now),
      totalVolume: TrainingMath.volume(valid),
      weeks: weeks,
      setsByMuscleThisWeek: setsByMuscle,
      muscleHeat: heat,
      prEvents: events.reversed.toList(),
      bestByExercise: bests,
      workoutDays: days,
      totalSets: valid.length,
    );
  }

  /// Série temporal de um exercício (uma entrada por sessão).
  static List<ExercisePoint> exerciseSeries(List<LoggedSet> sets, String exerciseId) {
    final mine = sets.where((s) => s.exerciseId == exerciseId && s.type.countsForStats && s.reps > 0);
    final bySession = groupBy(mine, (LoggedSet s) => s.sessionId.isEmpty ? s.date.toIso8601String() : s.sessionId);
    final points = bySession.values.map((list) {
      return ExercisePoint(
        date: list.first.date,
        maxWeight: list.map((s) => s.weight).max,
        bestE1rm: list.map((s) => TrainingMath.estimateOneRepMax(s.weight, s.reps)).max,
        volume: TrainingMath.volume(list),
        bestReps: list.map((s) => s.reps).max,
      );
    }).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return points;
  }

  /// Exercícios estagnados: ≥4 sessões e sem melhora de 1RM estimado nas
  /// últimas 3 em relação ao melhor anterior.
  static List<String> stagnantExercises(List<LoggedSet> sets) {
    final ids = sets.map((s) => s.exerciseId).toSet();
    final result = <String>[];
    for (final id in ids) {
      final series = exerciseSeries(sets, id);
      if (series.length < 4) continue;
      final before = series.sublist(0, series.length - 3).map((p) => p.bestE1rm).max;
      final recent = series.sublist(series.length - 3).map((p) => p.bestE1rm).max;
      if (recent <= before + 1e-6) result.add(id);
    }
    return result;
  }
}
