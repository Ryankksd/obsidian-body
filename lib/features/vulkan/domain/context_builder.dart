import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../progress/domain/progress_stats.dart';
import '../../workouts/domain/training_math.dart';
import '../../workouts/domain/training_models.dart';

/// Monta o resumo de contexto enviado ao Vulkan (somente com permissão do
/// usuário). Texto compacto, sem dados sensíveis como e-mail.
abstract final class VulkanContextBuilder {
  static String build({
    required String name,
    required TrainingGoal goal,
    required WeightUnit unit,
    required ProgressStats stats,
    required Map<String, String> exerciseNames,
    required List<String> stagnantExerciseIds,
    double? bodyWeight,
    double? bodyFat,
    List<String> routineNames = const [],
    DateTime? lastWorkout,
  }) {
    final b = StringBuffer()
      ..writeln('Nome: $name')
      ..writeln('Objetivo: ${goal.label}')
      ..writeln('Unidade: ${unit.key}');
    if (bodyWeight != null) b.writeln('Peso corporal: ${Fmt.number(bodyWeight)} kg');
    if (bodyFat != null) b.writeln('Gordura corporal: ${Fmt.number(bodyFat)}%');
    b
      ..writeln('Treinos concluídos (total): ${stats.totalWorkouts}')
      ..writeln('Treinos nesta semana: ${stats.workoutsThisWeek}')
      ..writeln('Sequência semanal: ${stats.weeklyStreak} semana(s)');
    if (lastWorkout != null) {
      final days = DateTime.now().difference(lastWorkout).inDays;
      b.writeln('Último treino: há $days dia(s)');
    }
    if (stats.weeks.isNotEmpty) {
      b.writeln('Treinos por semana (8 semanas, antiga → atual): ${stats.weeks.map((w) => w.workouts).join(', ')}');
      b.writeln(
        'Volume semanal (kg, antiga → atual): ${stats.weeks.map((w) => w.volume.round()).join(', ')}',
      );
    }
    if (stats.setsByMuscleThisWeek.isNotEmpty) {
      final parts = stats.setsByMuscleThisWeek.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      b.writeln('Séries por músculo nesta semana: ${parts.map((e) => '${Labels.muscle(e.key)} ${Fmt.number(e.value)}').join('; ')}');
    }
    if (stats.bestByExercise.isNotEmpty) {
      final top = stats.bestByExercise.entries.toList()
        ..sort((a, b) => b.value.maxOneRepMax.compareTo(a.value.maxOneRepMax));
      b.writeln('Melhores marcas (1RM estimado):');
      for (final e in top.take(10)) {
        final n = exerciseNames[e.key] ?? e.key;
        b.writeln('- $n: ${Fmt.number(e.value.maxOneRepMax.roundToDouble())} kg (carga máx. ${Fmt.number(e.value.maxWeight)} kg)');
      }
    }
    if (stats.prEvents.isNotEmpty) {
      b.writeln('PRs recentes:');
      for (final pr in stats.prEvents.take(5)) {
        b.writeln('- ${exerciseNames[pr.exerciseId] ?? pr.exerciseId}: ${Fmt.number(pr.weight)} kg × ${pr.reps} em ${Fmt.short(pr.date)}');
      }
    }
    if (stagnantExerciseIds.isNotEmpty) {
      b.writeln('Possível estagnação (sem melhora de 1RM nas últimas 3 sessões): '
          '${stagnantExerciseIds.map((id) => exerciseNames[id] ?? id).join(', ')}');
    }
    if (routineNames.isNotEmpty) b.writeln('Fichas salvas: ${routineNames.join(', ')}');
    b.writeln('Fórmula de 1RM: média Epley/Brzycki. Ex.: 100 kg × 5 ≈ ${Fmt.number(TrainingMath.estimateOneRepMax(100, 5).roundToDouble())} kg.');
    return b.toString();
  }
}
