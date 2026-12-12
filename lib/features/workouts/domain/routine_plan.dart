import 'dart:convert';

import '../../../core/utils/text_utils.dart';

/// Ficha estruturada (formato do bloco ```ficha``` do Vulkan).
class RoutinePlan {
  const RoutinePlan({required this.name, required this.description, required this.workouts});

  final String name;
  final String description;
  final List<PlanWorkout> workouts;

  int get exerciseCount => workouts.fold(0, (s, w) => s + w.exercises.length);

  static final _blockRegex = RegExp(r'```ficha\s*([\s\S]*?)```', multiLine: true);

  /// Extrai a ficha de uma resposta do Vulkan (ou null se não houver/for inválida).
  static RoutinePlan? tryParseFromMessage(String message) {
    final match = _blockRegex.firstMatch(message);
    if (match == null) return null;
    return tryParseJson(match.group(1)!.trim());
  }

  /// Remove o bloco técnico da mensagem exibida.
  static String stripBlock(String message) => message.replaceAll(_blockRegex, '').trim();

  static bool hasOpenBlock(String message) =>
      message.contains('```ficha') && _blockRegex.firstMatch(message) == null;

  static RoutinePlan? tryParseJson(String raw) {
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, dynamic>) return null;
      final workouts = (data['workouts'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(PlanWorkout.fromJson)
              .where((w) => w.exercises.isNotEmpty)
              .toList() ??
          const <PlanWorkout>[];
      if (workouts.isEmpty) return null;
      return RoutinePlan(
        name: (data['name'] as String?)?.trim().isNotEmpty == true ? data['name'] as String : 'Ficha do Vulkan',
        description: (data['description'] as String?) ?? '',
        workouts: workouts,
      );
    } catch (_) {
      return null;
    }
  }
}

class PlanWorkout {
  const PlanWorkout({required this.name, required this.exercises});

  final String name;
  final List<PlanExercise> exercises;

  factory PlanWorkout.fromJson(Map<String, dynamic> json) => PlanWorkout(
        name: (json['name'] as String?) ?? 'Treino',
        exercises: (json['exercises'] as List?)
                ?.whereType<Map<String, dynamic>>()
                .map(PlanExercise.fromJson)
                .where((e) => e.name.isNotEmpty)
                .toList() ??
            const [],
      );
}

class PlanExercise {
  const PlanExercise({
    required this.name,
    this.sets = 3,
    this.reps = 10,
    this.restSeconds,
    this.rpe,
    this.notes = '',
  });

  final String name;
  final int sets;
  final int reps;
  final int? restSeconds;
  final double? rpe;
  final String notes;

  factory PlanExercise.fromJson(Map<String, dynamic> json) {
    int parseInt(Object? v, int fallback) {
      if (v is num) return v.toInt();
      if (v is String) {
        final m = RegExp(r'\d+').firstMatch(v);
        if (m != null) return int.parse(m.group(0)!);
      }
      return fallback;
    }

    return PlanExercise(
      name: (json['name'] as String? ?? '').trim(),
      sets: parseInt(json['sets'], 3),
      reps: parseInt(json['reps'], 10),
      restSeconds: json['rest'] == null ? null : parseInt(json['rest'], 90),
      rpe: (json['rpe'] as num?)?.toDouble(),
      notes: (json['notes'] as String?) ?? '',
    );
  }

  /// Palpite de grupo muscular para exercícios que não existem na biblioteca.
  String get muscleGuess {
    final n = normalizeText(name);
    const map = {
      'supino': 'chest', 'crucifixo': 'chest', 'peito': 'chest', 'flexao': 'chest',
      'remada': 'back', 'puxada': 'back', 'barra fixa': 'back', 'pulldown': 'back',
      'desenvolvimento': 'shoulders', 'elevacao lateral': 'shoulders', 'ombro': 'shoulders',
      'rosca': 'biceps', 'triceps': 'triceps', 'agachamento': 'quads', 'leg press': 'quads',
      'extensora': 'quads', 'flexora': 'hamstrings', 'stiff': 'hamstrings', 'terra': 'back',
      'gluteo': 'glutes', 'pelvica': 'glutes', 'panturrilha': 'calves', 'abdominal': 'abs',
      'prancha': 'abs', 'encolhimento': 'traps',
    };
    for (final entry in map.entries) {
      if (n.contains(entry.key)) return entry.value;
    }
    return 'cardio';
  }
}
