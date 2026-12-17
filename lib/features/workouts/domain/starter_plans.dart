import 'routine_plan.dart';

/// Ficha pronta para quem não quer montar nada do zero.
class StarterPlan {
  const StarterPlan({
    required this.id,
    required this.level,
    required this.frequency,
    required this.where,
    required this.plan,
  });

  final String id;
  final String level;
  final String frequency;
  final String where;
  final RoutinePlan plan;
}

PlanExercise _e(String name, int sets, int reps, {int rest = 90, String notes = ''}) =>
    PlanExercise(name: name, sets: sets, reps: reps, restSeconds: rest, notes: notes);

/// Os nomes batem com a biblioteca de exercícios (exercise_seed.dart).
const _fullBodyA = [
  ('Leg press 45°', 3, 12),
  ('Supino na máquina', 3, 12),
  ('Puxada frontal', 3, 12),
  ('Desenvolvimento na máquina', 3, 12),
  ('Mesa flexora', 3, 12),
  ('Prancha', 3, 30),
];
const _fullBodyB = [
  ('Agachamento goblet', 3, 12),
  ('Remada baixa sentada', 3, 12),
  ('Supino reto com halteres', 3, 10),
  ('Cadeira extensora', 3, 12),
  ('Elevação lateral', 3, 12),
  ('Abdominal supra (crunch)', 3, 15),
];

List<PlanExercise> _list(List<(String, int, int)> items, {int rest = 90}) => [
  for (final (n, s, r) in items) _e(n, s, r, rest: rest),
];

final List<StarterPlan> kStarterPlans = [
  StarterPlan(
    id: 'starter_full_body',
    level: 'Iniciante',
    frequency: '3x por semana',
    where: 'Academia',
    plan: RoutinePlan(
      name: 'Iniciante · Corpo inteiro',
      description:
          'Para quem está começando. Alterne os treinos A e B, '
          'com 1 dia de descanso entre eles (ex.: seg, qua, sex). Use máquinas e pesos leves até pegar o jeito.',
      workouts: [
        PlanWorkout(name: 'Treino A', exercises: _list(_fullBodyA)),
        PlanWorkout(name: 'Treino B', exercises: _list(_fullBodyB)),
      ],
    ),
  ),
  StarterPlan(
    id: 'starter_home',
    level: 'Iniciante',
    frequency: '3x por semana',
    where: 'Em casa',
    plan: RoutinePlan(
      name: 'Em casa · Sem equipamento',
      description: 'Só com o peso do corpo, em qualquer lugar. Quando ficar fácil, aumente as repetições.',
      workouts: [
        PlanWorkout(
          name: 'Corpo inteiro em casa',
          exercises: _list(const [
            ('Agachamento livre (peso corporal)', 3, 15),
            ('Flexão de braço', 3, 10),
            ('Ponte de glúteo', 3, 15),
            ('Mergulho no banco', 3, 10),
            ('Superman', 3, 12),
            ('Prancha', 3, 30),
            ('Escalador (mountain climber)', 3, 20),
          ], rest: 60),
        ),
      ],
    ),
  ),
  StarterPlan(
    id: 'starter_abc',
    level: 'Intermediário',
    frequency: '3 a 6x por semana',
    where: 'Academia',
    plan: RoutinePlan(
      name: 'ABC · Hipertrofia',
      description: 'A: peito, ombro e tríceps. B: costas e bíceps. C: pernas. Faça na ordem e recomece.',
      workouts: [
        PlanWorkout(
          name: 'A · Peito, ombro e tríceps',
          exercises: _list(const [
            ('Supino reto com barra', 4, 8),
            ('Supino inclinado com halteres', 3, 10),
            ('Crucifixo com halteres', 3, 12),
            ('Desenvolvimento com halteres', 3, 10),
            ('Elevação lateral', 3, 12),
            ('Tríceps na polia com corda', 3, 12),
          ]),
        ),
        PlanWorkout(
          name: 'B · Costas e bíceps',
          exercises: _list(const [
            ('Puxada frontal', 4, 10),
            ('Remada curvada com barra', 3, 8),
            ('Remada unilateral com halter (serrote)', 3, 10),
            ('Face pull', 3, 15),
            ('Rosca direta com barra', 3, 10),
            ('Rosca martelo', 3, 12),
          ]),
        ),
        PlanWorkout(
          name: 'C · Pernas',
          exercises: _list(const [
            ('Agachamento livre', 4, 8),
            ('Leg press 45°', 3, 12),
            ('Cadeira extensora', 3, 12),
            ('Mesa flexora', 3, 12),
            ('Elevação pélvica com barra (hip thrust)', 3, 10),
            ('Panturrilha em pé', 4, 15),
          ]),
        ),
      ],
    ),
  ),
  StarterPlan(
    id: 'starter_upper_lower',
    level: 'Intermediário',
    frequency: '4x por semana',
    where: 'Academia',
    plan: RoutinePlan(
      name: 'Superior / Inferior',
      description: 'Dois treinos que se alternam: parte de cima e parte de baixo (ex.: seg, ter, qui, sex).',
      workouts: [
        PlanWorkout(
          name: 'Superior',
          exercises: _list(const [
            ('Supino reto com barra', 4, 8),
            ('Remada curvada com barra', 4, 8),
            ('Desenvolvimento com halteres', 3, 10),
            ('Puxada frontal', 3, 10),
            ('Rosca alternada com halteres', 3, 12),
            ('Tríceps na polia (barra)', 3, 12),
          ]),
        ),
        PlanWorkout(
          name: 'Inferior',
          exercises: _list(const [
            ('Agachamento livre', 4, 8),
            ('Levantamento terra romeno', 3, 10),
            ('Leg press 45°', 3, 12),
            ('Cadeira flexora', 3, 12),
            ('Panturrilha em pé', 4, 15),
            ('Prancha', 3, 40),
          ]),
        ),
      ],
    ),
  ),
];
