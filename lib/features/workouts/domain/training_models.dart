import 'dart:convert';

/// Tipos de série.
enum SetType {
  warmup('warmup', 'Aquecimento', 'A'),
  normal('normal', 'Normal', ''),
  dropSet('drop', 'Drop set', 'D'),
  failure('failure', 'Falha', 'F');

  const SetType(this.key, this.label, this.badge);
  final String key;
  final String label;
  final String badge;

  static SetType fromKey(String? key) =>
      SetType.values.firstWhere((t) => t.key == key, orElse: () => SetType.normal);

  /// Séries de aquecimento não contam para volume nem PRs.
  bool get countsForStats => this != SetType.warmup;
}

/// Série planejada dentro de um treino-modelo.
class PlannedSet {
  const PlannedSet({
    this.type = SetType.normal,
    this.reps = 10,
    this.weight = 0,
    this.rpe,
    this.rir,
    this.restSeconds,
  });

  final SetType type;
  final int reps;
  final double weight;
  final double? rpe;
  final int? rir;
  final int? restSeconds;

  PlannedSet copyWith({SetType? type, int? reps, double? weight, double? rpe, int? rir, int? restSeconds}) =>
      PlannedSet(
        type: type ?? this.type,
        reps: reps ?? this.reps,
        weight: weight ?? this.weight,
        rpe: rpe ?? this.rpe,
        rir: rir ?? this.rir,
        restSeconds: restSeconds ?? this.restSeconds,
      );

  Map<String, dynamic> toJson() => {
        'type': type.key,
        'reps': reps,
        'weight': weight,
        if (rpe != null) 'rpe': rpe,
        if (rir != null) 'rir': rir,
        if (restSeconds != null) 'rest': restSeconds,
      };

  factory PlannedSet.fromJson(Map<String, dynamic> json) => PlannedSet(
        type: SetType.fromKey(json['type'] as String?),
        reps: (json['reps'] as num?)?.toInt() ?? 10,
        weight: (json['weight'] as num?)?.toDouble() ?? 0,
        rpe: (json['rpe'] as num?)?.toDouble(),
        rir: (json['rir'] as num?)?.toInt(),
        restSeconds: (json['rest'] as num?)?.toInt(),
      );

  static List<PlannedSet> listFromJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded.whereType<Map<String, dynamic>>().map(PlannedSet.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }

  static String listToJson(List<PlannedSet> sets) => jsonEncode(sets.map((s) => s.toJson()).toList());
}

/// Uma série executada, independente da camada de dados (para cálculos).
class LoggedSet {
  const LoggedSet({
    required this.exerciseId,
    required this.weight,
    required this.reps,
    required this.date,
    this.type = SetType.normal,
    this.sessionId = '',
  });

  final String exerciseId;
  final double weight;
  final int reps;
  final DateTime date;
  final SetType type;
  final String sessionId;

  double get volume => weight * reps;
}

/// Objetivo de treino do usuário.
enum TrainingGoal {
  hypertrophy('hypertrophy', 'Hipertrofia'),
  strength('strength', 'Força'),
  fatLoss('fat_loss', 'Emagrecimento');

  const TrainingGoal(this.key, this.label);
  final String key;
  final String label;

  static TrainingGoal fromKey(String? k) =>
      TrainingGoal.values.firstWhere((g) => g.key == k, orElse: () => TrainingGoal.hypertrophy);
}

/// Unidade de peso.
enum WeightUnit {
  kg('kg'),
  lb('lb');

  const WeightUnit(this.key);
  final String key;
  static WeightUnit fromKey(String? k) => k == 'lb' ? WeightUnit.lb : WeightUnit.kg;
}
