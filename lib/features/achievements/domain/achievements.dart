import '../../progress/domain/progress_stats.dart';

/// Conquistas temáticas da forja. Derivadas das estatísticas (não precisam
/// ser armazenadas: são recalculadas e sempre consistentes entre aparelhos).
class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.tier,
    required this.progress,
    required this.target,
  });

  final String id;
  final String title;
  final String description;

  /// 0 = rocha, 1 = vidro, 2 = obsidiana, 3 = lava (raridade crescente).
  final int tier;
  final double progress;
  final double target;

  bool get unlocked => progress >= target;
  double get ratio => target <= 0 ? 1 : (progress / target).clamp(0.0, 1.0);
}

abstract final class Achievements {
  static List<Achievement> evaluate(ProgressStats s) {
    final prCount = s.prEvents.length.toDouble();
    final workouts = s.totalWorkouts.toDouble();
    final tons = s.totalVolume / 1000;
    return [
      Achievement(id: 'rocha_bruta', title: 'Rocha Bruta', description: 'Conclua seu primeiro treino.', tier: 0, progress: workouts, target: 1),
      Achievement(id: 'primeira_fissura', title: 'Primeira Fissura', description: 'Bata seu primeiro recorde pessoal.', tier: 0, progress: prCount, target: 1),
      Achievement(id: 'brasa_acesa', title: 'Brasa Acesa', description: 'Treine 3 vezes em uma semana.', tier: 0, progress: s.weeks.isEmpty ? 0 : s.weeks.map((w) => w.workouts).fold(0, (a, b) => a > b ? a : b).toDouble(), target: 3),
      Achievement(id: 'lapidado', title: 'Lapidado', description: 'Complete 10 treinos.', tier: 1, progress: workouts, target: 10),
      Achievement(id: 'pressao_constante', title: 'Pressão Constante', description: 'Mantenha 4 semanas seguidas de treino.', tier: 1, progress: s.weeklyStreak.toDouble(), target: 4),
      Achievement(id: 'fluxo_de_magma', title: 'Fluxo de Magma', description: 'Bata 10 recordes pessoais.', tier: 1, progress: prCount, target: 10),
      Achievement(id: 'tonelada', title: 'Mil Quilos de Pressão', description: 'Levante 10 toneladas no total.', tier: 1, progress: tons, target: 10),
      Achievement(id: 'vidro_vulcanico', title: 'Vidro Vulcânico', description: 'Complete 50 treinos.', tier: 2, progress: workouts, target: 50),
      Achievement(id: 'forja_ininterrupta', title: 'Forja Ininterrupta', description: '12 semanas seguidas de treino.', tier: 2, progress: s.weeklyStreak.toDouble(), target: 12),
      Achievement(id: 'montanha', title: 'Montanha Movida', description: 'Levante 100 toneladas no total.', tier: 2, progress: tons, target: 100),
      Achievement(id: 'obsidiana_pura', title: 'Obsidiana Pura', description: 'Complete 150 treinos.', tier: 3, progress: workouts, target: 150),
      Achievement(id: 'coracao_do_vulcao', title: 'Coração do Vulcão', description: 'Bata 50 recordes pessoais.', tier: 3, progress: prCount, target: 50),
      Achievement(id: 'erupcao', title: 'Erupção', description: '7 dias seguidos de treino.', tier: 3, progress: s.dailyStreak.toDouble(), target: 7),
    ];
  }

  static String tierName(int tier) => switch (tier) {
        0 => 'Rocha',
        1 => 'Vidro',
        2 => 'Obsidiana',
        _ => 'Lava',
      };
}
