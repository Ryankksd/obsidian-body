import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian_body/data/seed/exercise_seed.dart';
import 'package:obsidian_body/features/workouts/domain/starter_plans.dart';

void main() {
  test('todo exercício das fichas prontas existe na biblioteca', () {
    final names = {for (final e in kSeedExercises) e.name};
    for (final p in kStarterPlans) {
      expect(p.plan.workouts, isNotEmpty, reason: p.id);
      for (final w in p.plan.workouts) {
        for (final e in w.exercises) {
          expect(names, contains(e.name), reason: '${p.id} / ${w.name}');
        }
      }
    }
  });

  test('ids das fichas prontas são únicos', () {
    final ids = kStarterPlans.map((p) => p.id).toSet();
    expect(ids.length, kStarterPlans.length);
  });
}
