import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/labels.dart';
import '../../achievements/domain/achievements.dart';
import '../../exercises/data/exercise_repository.dart';
import '../../workouts/data/session_repository.dart';
import '../domain/progress_stats.dart';

final muscleInfoProvider = Provider<Map<String, MuscleInfo>>((ref) {
  final map = ref.watch(exerciseMapProvider).value ?? const {};
  return {
    for (final e in map.values) e.id: (muscle: e.muscle, secondary: Labels.splitMuscles(e.secondaryMuscles)),
  };
});

final progressStatsProvider = FutureProvider<ProgressStats>((ref) async {
  final sets = await ref.watch(allLoggedSetsProvider.future);
  final history = await ref.watch(sessionHistoryProvider.future);
  final muscles = ref.watch(muscleInfoProvider);
  return ProgressStats.compute(
    sets: sets,
    muscles: muscles,
    sessionDates: history.map((s) => s.session.startedAt.toLocal()).toList(),
    now: DateTime.now(),
  );
});

final achievementsProvider = Provider<List<Achievement>>((ref) {
  final stats = ref.watch(progressStatsProvider).value ?? ProgressStats.empty;
  return Achievements.evaluate(stats);
});

final exerciseSeriesProvider = FutureProvider.family<List<ExercisePoint>, String>((ref, exerciseId) async {
  final sets = await ref.watch(allLoggedSetsProvider.future);
  return ProgressStats.exerciseSeries(sets, exerciseId);
});
