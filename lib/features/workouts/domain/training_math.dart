import 'dart:math' as math;

import 'package:collection/collection.dart';

import 'training_models.dart';

/// Fórmulas e regras de treino. Tudo puro e testável.
abstract final class TrainingMath {
  static const double kgPerLb = 0.45359237;

  static double kgToLb(double kg) => kg / kgPerLb;
  static double lbToKg(double lb) => lb * kgPerLb;

  // ------------------------------------------------------------------ 1RM

  /// Epley: 1RM = w × (1 + reps/30). Para 1 rep, retorna o próprio peso.
  static double epley(double weight, int reps) {
    if (weight <= 0 || reps <= 0) return 0;
    if (reps == 1) return weight;
    return weight * (1 + reps / 30);
  }

  /// Brzycki: 1RM = w × 36 / (37 − reps). Válida até ~12 reps; acima disso
  /// a fórmula perde precisão, então limitamos em 36 reps para evitar divisão
  /// por zero/negativa.
  static double brzycki(double weight, int reps) {
    if (weight <= 0 || reps <= 0) return 0;
    if (reps == 1) return weight;
    final r = math.min(reps, 36);
    return weight * 36 / (37 - r);
  }

  /// Estimativa padrão do app: média das duas fórmulas até 10 reps; acima
  /// disso usa Epley (Brzycki superestima muito em reps altas).
  static double estimateOneRepMax(double weight, int reps) {
    if (reps <= 10) return (epley(weight, reps) + brzycki(weight, reps)) / 2;
    return epley(weight, reps);
  }

  /// Percentual de 1RM aproximado para N repetições (inverso de Epley).
  static double percentForReps(int reps) {
    if (reps <= 1) return 1;
    return 1 / (1 + reps / 30);
  }

  // ------------------------------------------------------------------ Volume

  /// Volume (tonelagem) = Σ peso × reps, ignorando aquecimento.
  static double volume(Iterable<LoggedSet> sets) =>
      sets.where((s) => s.type.countsForStats).fold(0.0, (sum, s) => sum + s.volume);

  /// Número de séries válidas (não aquecimento) por grupo muscular.
  /// Músculos secundários contam meia série.
  static Map<String, double> weeklySetsByMuscle(
    Iterable<LoggedSet> sets,
    Map<String, ({String muscle, List<String> secondary})> exerciseMuscles,
  ) {
    final result = <String, double>{};
    for (final s in sets) {
      if (!s.type.countsForStats) continue;
      final info = exerciseMuscles[s.exerciseId];
      if (info == null) continue;
      result.update(info.muscle, (v) => v + 1, ifAbsent: () => 1);
      for (final m in info.secondary) {
        if (m.isEmpty) continue;
        result.update(m, (v) => v + 0.5, ifAbsent: () => 0.5);
      }
    }
    return result;
  }

  // ------------------------------------------------------------------ PRs

  /// Melhores marcas de um exercício a partir do histórico.
  static PersonalBests bests(Iterable<LoggedSet> sets) {
    double maxWeight = 0;
    double max1rm = 0;
    double maxVolumeSet = 0;
    int maxReps = 0;
    for (final s in sets) {
      if (!s.type.countsForStats || s.reps <= 0) continue;
      maxWeight = math.max(maxWeight, s.weight);
      max1rm = math.max(max1rm, estimateOneRepMax(s.weight, s.reps));
      maxVolumeSet = math.max(maxVolumeSet, s.volume);
      maxReps = math.max(maxReps, s.reps);
    }
    return PersonalBests(
      maxWeight: maxWeight,
      maxOneRepMax: max1rm,
      maxSetVolume: maxVolumeSet,
      maxReps: maxReps,
    );
  }

  /// Detecta se [candidate] bate algum recorde em relação ao [history]
  /// (séries anteriores do mesmo exercício). Retorna os tipos de PR batidos.
  ///
  /// Regras:
  /// - Sem histórico, a primeira série válida não é PR (evita "PR" em tudo
  ///   no primeiro treino).
  /// - Peso: maior carga já levantada (com ao menos 1 rep).
  /// - 1RM estimado: maior estimativa.
  /// - Volume da série: maior peso × reps.
  /// - Repetições só contam como PR para exercícios de peso corporal
  ///   (peso 0).
  static Set<PrType> detectPrs(LoggedSet candidate, Iterable<LoggedSet> history) {
    if (!candidate.type.countsForStats || candidate.reps <= 0) return const {};
    final valid = history.where((s) => s.type.countsForStats && s.reps > 0).toList();
    if (valid.isEmpty) return const {};
    final b = bests(valid);
    final prs = <PrType>{};
    const eps = 1e-6;
    if (candidate.weight > 0) {
      if (candidate.weight > b.maxWeight + eps) prs.add(PrType.weight);
      if (estimateOneRepMax(candidate.weight, candidate.reps) > b.maxOneRepMax + eps) {
        prs.add(PrType.oneRepMax);
      }
      if (candidate.volume > b.maxSetVolume + eps) prs.add(PrType.volume);
    } else if (candidate.reps > b.maxReps) {
      prs.add(PrType.reps);
    }
    return prs;
  }

  // ------------------------------------------------------------------ Progressão

  /// Sugestão de sobrecarga progressiva por dupla progressão.
  ///
  /// [lastSets]: séries válidas da última sessão do exercício.
  /// [targetRepsMin]/[targetRepsMax]: faixa de repetições alvo.
  /// [increment]: menor incremento de carga disponível (ex.: 2,5 kg).
  static ProgressionSuggestion suggestProgression({
    required List<LoggedSet> lastSets,
    int targetRepsMin = 8,
    int targetRepsMax = 12,
    double increment = 2.5,
    double? lastRpe,
  }) {
    final working = lastSets.where((s) => s.type.countsForStats && s.reps > 0).toList();
    if (working.isEmpty) {
      return const ProgressionSuggestion(
        action: ProgressionAction.establish,
        message: 'Sem histórico ainda. Escolha uma carga em que você termine a série com 2–3 reps de reserva.',
      );
    }
    final topWeight = working.map((s) => s.weight).max;
    final topSets = working.where((s) => (s.weight - topWeight).abs() < 1e-6).toList();
    final minReps = topSets.map((s) => s.reps).min;
    final allHitTop = topSets.every((s) => s.reps >= targetRepsMax);

    if (lastRpe != null && lastRpe >= 9.5 && minReps < targetRepsMin) {
      final reduced = _roundTo(topWeight * 0.9, increment);
      return ProgressionSuggestion(
        action: ProgressionAction.deload,
        weight: reduced,
        reps: targetRepsMin,
        message:
            'Você chegou no limite abaixo da faixa alvo. Reduza para ${_fmt(reduced)} e reconstrua com técnica limpa.',
      );
    }
    if (allHitTop) {
      final next = topWeight + increment;
      return ProgressionSuggestion(
        action: ProgressionAction.increaseWeight,
        weight: next,
        reps: targetRepsMin,
        message:
            'Todas as séries bateram $targetRepsMax reps. Suba para ${_fmt(next)} e volte para $targetRepsMin reps.',
      );
    }
    if (minReps < targetRepsMin) {
      return ProgressionSuggestion(
        action: ProgressionAction.keep,
        weight: topWeight,
        reps: targetRepsMin,
        message: 'Mantenha ${_fmt(topWeight)} até completar ao menos $targetRepsMin reps em todas as séries.',
      );
    }
    return ProgressionSuggestion(
      action: ProgressionAction.increaseReps,
      weight: topWeight,
      reps: math.min(minReps + 1, targetRepsMax),
      message: 'Mantenha ${_fmt(topWeight)} e busque +1 rep por série (alvo: ${math.min(minReps + 1, targetRepsMax)}).',
    );
  }

  // ------------------------------------------------------------------ Anilhas

  /// Calcula as anilhas por lado para atingir [target] numa barra de
  /// [barWeight]. Usa estratégia gulosa (anilhas maiores primeiro), que é
  /// ótima para conjuntos de anilhas padrão. [available] são os pesos de
  /// anilha disponíveis (infinitos pares de cada).
  static PlateResult plates({
    required double target,
    double barWeight = 20,
    List<double> available = const [25, 20, 15, 10, 5, 2.5, 1.25],
  }) {
    if (target <= barWeight) {
      return PlateResult(perSide: const [], achieved: barWeight, remainder: math.max(0, target - barWeight));
    }
    var perSideRemaining = (target - barWeight) / 2;
    final sorted = [...available]..sort((a, b) => b.compareTo(a));
    final perSide = <double>[];
    for (final p in sorted) {
      while (perSideRemaining + 1e-9 >= p) {
        perSide.add(p);
        perSideRemaining -= p;
      }
    }
    final achieved = barWeight + perSide.sum * 2;
    return PlateResult(perSide: perSide, achieved: achieved, remainder: (target - achieved).clamp(0, double.infinity));
  }

  // ------------------------------------------------------------------ Aquecimento

  /// Gera séries de aquecimento progressivas até a carga de trabalho.
  /// Esquema: barra × 10, 40% × 8, 60% × 5, 75% × 3, 85% × 1 (os passos
  /// abaixo do peso da barra são omitidos; cargas arredondadas a [increment]).
  static List<WarmupStep> warmup({
    required double workingWeight,
    double barWeight = 20,
    double increment = 2.5,
  }) {
    if (workingWeight <= 0) return const [];
    if (workingWeight <= barWeight) return [WarmupStep(weight: workingWeight * 0.5, reps: 10, percent: 0.5)];
    final steps = <WarmupStep>[WarmupStep(weight: barWeight, reps: 10, percent: barWeight / workingWeight)];
    const scheme = [(0.40, 8), (0.60, 5), (0.75, 3), (0.85, 1)];
    for (final (pct, reps) in scheme) {
      final w = _roundTo(workingWeight * pct, increment);
      if (w <= steps.last.weight + 1e-6) continue;
      if (w >= workingWeight) break;
      steps.add(WarmupStep(weight: w, reps: reps, percent: pct));
    }
    return steps;
  }

  // ------------------------------------------------------------------ Sequência

  /// Sequência (streak) em semanas consecutivas com ao menos
  /// [minPerWeek] treinos, contando a semana atual se já atingiu a meta
  /// ou se ainda está em andamento sem quebrar a anterior.
  static int weeklyStreak(Iterable<DateTime> workoutDays, DateTime now, {int minPerWeek = 1}) {
    final counts = <DateTime, int>{};
    for (final d in workoutDays) {
      final w = startOfWeek(d);
      counts.update(w, (v) => v + 1, ifAbsent: () => 1);
    }
    var week = startOfWeek(now);
    var streak = 0;
    if ((counts[week] ?? 0) >= minPerWeek) streak++;
    week = week.subtract(const Duration(days: 7));
    while ((counts[week] ?? 0) >= minPerWeek) {
      streak++;
      week = week.subtract(const Duration(days: 7));
    }
    return streak;
  }

  /// Sequência em dias consecutivos (hoje ou ontem precisam ter treino).
  static int dailyStreak(Iterable<DateTime> workoutDays, DateTime now) {
    final days = workoutDays.map(dateOnly).toSet();
    var day = dateOnly(now);
    if (!days.contains(day)) day = day.subtract(const Duration(days: 1));
    var streak = 0;
    while (days.contains(day)) {
      streak++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return streak;
  }

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Segunda-feira da semana de [d] (padrão brasileiro de semana de treino).
  static DateTime startOfWeek(DateTime d) {
    final day = dateOnly(d);
    return DateTime(day.year, day.month, day.day - (day.weekday - DateTime.monday));
  }

  static double _roundTo(double value, double step) => step <= 0 ? value : (value / step).round() * step;

  static String _fmt(double w) {
    final s = w == w.roundToDouble() ? w.toStringAsFixed(0) : w.toStringAsFixed(w * 4 == (w * 4).round() ? 2 : 1);
    return '${s.replaceAll('.', ',')} kg';
  }
}

class PersonalBests {
  const PersonalBests({
    required this.maxWeight,
    required this.maxOneRepMax,
    required this.maxSetVolume,
    required this.maxReps,
  });

  final double maxWeight;
  final double maxOneRepMax;
  final double maxSetVolume;
  final int maxReps;
}

enum PrType {
  weight('Carga máxima'),
  oneRepMax('1RM estimado'),
  volume('Volume da série'),
  reps('Repetições');

  const PrType(this.label);
  final String label;
}

enum ProgressionAction { establish, increaseWeight, increaseReps, keep, deload }

class ProgressionSuggestion {
  const ProgressionSuggestion({required this.action, required this.message, this.weight, this.reps});

  final ProgressionAction action;
  final String message;
  final double? weight;
  final int? reps;
}

class PlateResult {
  const PlateResult({required this.perSide, required this.achieved, required this.remainder});

  final List<double> perSide;
  final double achieved;
  final double remainder;

  bool get exact => remainder < 1e-6;
}

class WarmupStep {
  const WarmupStep({required this.weight, required this.reps, required this.percent});

  final double weight;
  final int reps;
  final double percent;
}
