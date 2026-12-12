import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian_body/features/workouts/domain/training_math.dart';
import 'package:obsidian_body/features/workouts/domain/training_models.dart';

LoggedSet s(double w, int r, {SetType type = SetType.normal, String ex = 'ex', DateTime? date}) =>
    LoggedSet(exerciseId: ex, weight: w, reps: r, type: type, date: date ?? DateTime(2026, 1, 1));

void main() {
  group('1RM', () {
    test('Epley: 100 kg × 10 = 133,3 kg', () {
      expect(TrainingMath.epley(100, 10), closeTo(133.33, 0.01));
    });
    test('Brzycki: 100 kg × 10 = 133,3 kg', () {
      expect(TrainingMath.brzycki(100, 10), closeTo(133.33, 0.01));
    });
    test('Brzycki diverge de Epley em reps baixas', () {
      expect(TrainingMath.brzycki(100, 5), closeTo(112.5, 0.01));
      expect(TrainingMath.epley(100, 5), closeTo(116.67, 0.01));
    });
    test('1 repetição retorna o próprio peso', () {
      expect(TrainingMath.epley(140, 1), 140);
      expect(TrainingMath.brzycki(140, 1), 140);
      expect(TrainingMath.estimateOneRepMax(140, 1), 140);
    });
    test('entradas inválidas retornam 0', () {
      expect(TrainingMath.epley(0, 5), 0);
      expect(TrainingMath.brzycki(100, 0), 0);
    });
    test('Brzycki não explode com reps altas', () {
      expect(TrainingMath.brzycki(50, 40).isFinite, isTrue);
      expect(TrainingMath.brzycki(50, 40), greaterThan(0));
    });
    test('estimativa padrão: média até 10 reps, Epley acima', () {
      expect(TrainingMath.estimateOneRepMax(100, 5), closeTo((112.5 + 116.67) / 2, 0.01));
      expect(TrainingMath.estimateOneRepMax(60, 15), TrainingMath.epley(60, 15));
    });
  });

  group('volume', () {
    test('soma peso × reps ignorando aquecimento', () {
      final v = TrainingMath.volume([
        s(20, 10, type: SetType.warmup),
        s(100, 8),
        s(100, 6, type: SetType.failure),
        s(80, 10, type: SetType.dropSet),
      ]);
      expect(v, 800 + 600 + 800);
    });
    test('séries por músculo: secundário conta meia série', () {
      final sets = [s(100, 8, ex: 'supino'), s(100, 8, ex: 'supino'), s(20, 10, ex: 'supino', type: SetType.warmup)];
      final map = TrainingMath.weeklySetsByMuscle(sets, {
        'supino': (muscle: 'chest', secondary: ['triceps', 'shoulders']),
      });
      expect(map['chest'], 2);
      expect(map['triceps'], 1);
      expect(map['shoulders'], 1);
    });
  });

  group('detecção de PR', () {
    final history = [s(100, 8), s(100, 7), s(90, 10)];

    test('sem histórico não há PR', () {
      expect(TrainingMath.detectPrs(s(100, 5), const []), isEmpty);
    });
    test('carga maior = PR de carga e 1RM', () {
      final prs = TrainingMath.detectPrs(s(105, 8), history);
      expect(prs, containsAll([PrType.weight, PrType.oneRepMax]));
    });
    test('mesma carga com mais reps = PR de 1RM e volume, não de carga', () {
      final prs = TrainingMath.detectPrs(s(100, 10), history);
      expect(prs, contains(PrType.oneRepMax));
      expect(prs, contains(PrType.volume));
      expect(prs, isNot(contains(PrType.weight)));
    });
    test('série pior não é PR', () {
      expect(TrainingMath.detectPrs(s(80, 8), history), isEmpty);
    });
    test('aquecimento nunca é PR', () {
      expect(TrainingMath.detectPrs(s(200, 10, type: SetType.warmup), history), isEmpty);
    });
    test('peso corporal: mais reps = PR de repetições', () {
      final prs = TrainingMath.detectPrs(s(0, 15), [s(0, 12), s(0, 10)]);
      expect(prs, {PrType.reps});
    });
    test('empate não é PR', () {
      expect(TrainingMath.detectPrs(s(100, 8), history), isEmpty);
    });
  });

  group('sobrecarga progressiva', () {
    test('sem histórico: estabelecer carga', () {
      expect(TrainingMath.suggestProgression(lastSets: const []).action, ProgressionAction.establish);
    });
    test('todas as séries no topo da faixa: subir carga', () {
      final sug = TrainingMath.suggestProgression(lastSets: [s(60, 12), s(60, 12), s(60, 12)]);
      expect(sug.action, ProgressionAction.increaseWeight);
      expect(sug.weight, 62.5);
      expect(sug.reps, 8);
    });
    test('dentro da faixa: buscar +1 rep', () {
      final sug = TrainingMath.suggestProgression(lastSets: [s(60, 10), s(60, 9)]);
      expect(sug.action, ProgressionAction.increaseReps);
      expect(sug.reps, 10);
    });
    test('abaixo da faixa: manter', () {
      final sug = TrainingMath.suggestProgression(lastSets: [s(60, 8), s(60, 6)]);
      expect(sug.action, ProgressionAction.keep);
      expect(sug.weight, 60);
    });
    test('RPE no limite abaixo da faixa: deload de ~10%', () {
      final sug = TrainingMath.suggestProgression(lastSets: [s(100, 6)], lastRpe: 10);
      expect(sug.action, ProgressionAction.deload);
      expect(sug.weight, 90);
    });
    test('respeita incremento customizado e ignora aquecimento', () {
      final sug = TrainingMath.suggestProgression(
        lastSets: [s(20, 10, type: SetType.warmup), s(30, 12), s(30, 12)],
        increment: 1,
      );
      expect(sug.weight, 31);
    });
  });

  group('calculadora de anilhas', () {
    test('100 kg na barra de 20: 25 + 15 por lado', () {
      final r = TrainingMath.plates(target: 100);
      expect(r.perSide, [25, 15]);
      expect(r.exact, isTrue);
    });
    test('carga não exata informa o restante', () {
      final r = TrainingMath.plates(target: 101);
      expect(r.achieved, 100);
      expect(r.remainder, closeTo(1, 1e-9));
      expect(r.exact, isFalse);
    });
    test('alvo menor que a barra: só a barra', () {
      final r = TrainingMath.plates(target: 15);
      expect(r.perSide, isEmpty);
      expect(r.achieved, 20);
    });
    test('anilhas pequenas', () {
      expect(TrainingMath.plates(target: 22.5).perSide, [1.25]);
    });
  });

  group('aquecimento', () {
    test('rampa progressiva até a carga de trabalho', () {
      final steps = TrainingMath.warmup(workingWeight: 100);
      expect(steps.first.weight, 20);
      expect(steps.first.reps, 10);
      expect(steps.map((e) => e.weight), [20, 40, 60, 75, 85]);
      expect(steps.every((e) => e.weight < 100), isTrue);
    });
    test('carga leve pula passos abaixo da barra', () {
      final steps = TrainingMath.warmup(workingWeight: 40);
      expect(steps.first.weight, 20);
      for (var i = 1; i < steps.length; i++) {
        expect(steps[i].weight, greaterThan(steps[i - 1].weight));
      }
    });
    test('carga menor ou igual à barra: um passo de 50%', () {
      final steps = TrainingMath.warmup(workingWeight: 20);
      expect(steps, hasLength(1));
      expect(steps.single.weight, 10);
    });
    test('carga zero: sem aquecimento', () {
      expect(TrainingMath.warmup(workingWeight: 0), isEmpty);
    });
  });

  group('sequência', () {
    final now = DateTime(2026, 12, 10); // quinta-feira
    test('semana começa na segunda', () {
      expect(TrainingMath.startOfWeek(now), DateTime(2026, 12, 7));
      expect(TrainingMath.startOfWeek(DateTime(2026, 12, 13)), DateTime(2026, 12, 7));
    });
    test('semanas consecutivas', () {
      final days = [DateTime(2026, 12, 8), DateTime(2026, 12, 1), DateTime(2026, 11, 24), DateTime(2026, 11, 3)];
      expect(TrainingMath.weeklyStreak(days, now), 3);
    });
    test('semana atual ainda sem treino não quebra a sequência', () {
      final days = [DateTime(2026, 12, 1), DateTime(2026, 11, 24)];
      expect(TrainingMath.weeklyStreak(days, now), 2);
    });
    test('dias consecutivos contando a partir de ontem', () {
      final days = [DateTime(2026, 12, 9), DateTime(2026, 12, 8), DateTime(2026, 12, 6)];
      expect(TrainingMath.dailyStreak(days, now), 2);
    });
    test('sem treino ontem nem hoje: sequência zero', () {
      expect(TrainingMath.dailyStreak([DateTime(2026, 12, 1)], now), 0);
    });
  });

  test('conversão kg/lb', () {
    expect(TrainingMath.kgToLb(100), closeTo(220.46, 0.01));
    expect(TrainingMath.lbToKg(TrainingMath.kgToLb(80)), closeTo(80, 1e-9));
  });
}
