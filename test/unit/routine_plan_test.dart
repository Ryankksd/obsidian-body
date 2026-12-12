import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian_body/features/workouts/domain/routine_plan.dart';

void main() {
  const message = '''
Aqui está sua ficha. Sem desculpas.

```ficha
{"name": "PPL Vulcânico", "description": "6x por semana",
 "workouts": [
   {"name": "Push", "exercises": [
     {"name": "Supino reto com barra", "sets": 4, "reps": "6-8", "rest": 150, "rpe": 8},
     {"name": "Desenvolvimento com halteres", "sets": 3, "reps": 10}
   ]},
   {"name": "Vazio", "exercises": []}
 ]}
```

Agora vá treinar.''';

  test('extrai a ficha do bloco ```ficha```', () {
    final plan = RoutinePlan.tryParseFromMessage(message);
    expect(plan, isNotNull);
    expect(plan!.name, 'PPL Vulcânico');
    expect(plan.workouts, hasLength(1), reason: 'treinos vazios são descartados');
    final first = plan.workouts.single.exercises.first;
    expect(first.sets, 4);
    expect(first.reps, 6, reason: 'faixa "6-8" usa o primeiro número');
    expect(first.restSeconds, 150);
    expect(first.rpe, 8);
    expect(plan.exerciseCount, 2);
  });

  test('remove o bloco técnico da mensagem exibida', () {
    final text = RoutinePlan.stripBlock(message);
    expect(text, isNot(contains('```')));
    expect(text, contains('Agora vá treinar.'));
  });

  test('detecta bloco ainda aberto durante o streaming', () {
    expect(RoutinePlan.hasOpenBlock('Montando...\n```ficha\n{"name":'), isTrue);
    expect(RoutinePlan.hasOpenBlock(message), isFalse);
  });

  test('JSON inválido ou sem treinos retorna null', () {
    expect(RoutinePlan.tryParseFromMessage('```ficha\n{quebrado\n```'), isNull);
    expect(RoutinePlan.tryParseJson('{"name":"x","workouts":[]}'), isNull);
    expect(RoutinePlan.tryParseFromMessage('sem ficha'), isNull);
  });

  test('palpite de músculo para exercício fora da biblioteca', () {
    expect(const PlanExercise(name: 'Supino maluco').muscleGuess, 'chest');
    expect(const PlanExercise(name: 'Agachamento búlgaro').muscleGuess, isNotEmpty);
  });
}
