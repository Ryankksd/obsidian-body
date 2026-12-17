import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../settings/data/app_settings.dart';
import '../../settings/data/profile_repository.dart';
import '../../workouts/domain/training_math.dart';
import '../../workouts/domain/training_models.dart';
import 'plate_calculator.dart';

class ToolsPage extends StatelessWidget {
  const ToolsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cols = Responsive.columns(context, mobile: 1, tablet: 2, desktop: 3);
    return ListView(
      padding: Responsive.pagePadding(context),
      children: [
        PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PageHeader(title: 'Ferramentas', subtitle: 'Cálculos rápidos para a forja'),
              ResponsiveGrid(
                columns: cols,
                children: const [
                  ObsidianCard(child: PlateCalculator()),
                  ObsidianCard(child: _OneRmCalculator()),
                  ObsidianCard(child: _WarmupCalculator()),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OneRmCalculator extends ConsumerStatefulWidget {
  const _OneRmCalculator();

  @override
  ConsumerState<_OneRmCalculator> createState() => _OneRmCalculatorState();
}

class _OneRmCalculatorState extends ConsumerState<_OneRmCalculator> {
  final _weight = TextEditingController(text: '100');
  final _reps = TextEditingController(text: '5');

  @override
  void dispose() {
    _weight.dispose();
    _reps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(unitProvider);
    final t = Theme.of(context).textTheme;
    final w = Fmt.parseDecimal(_weight.text) ?? 0;
    final r = int.tryParse(_reps.text) ?? 0;
    final epley = TrainingMath.epley(w, r);
    final brzycki = TrainingMath.brzycki(w, r);
    final est = TrainingMath.estimateOneRepMax(w, r);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Estimativa de 1RM', style: t.headlineSmall)),
            const HelpButton(
              title: 'Estimativa de 1RM',
              text: '1RM é o peso máximo que você levantaria uma única vez. '
                  'Em vez de testar (o que é arriscado), coloque um peso e quantas repetições conseguiu fazer com ele: '
                  'o app calcula o seu máximo e quanto peso usar para 3, 5, 8 ou 12 repetições.',
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _weight,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Carga (${unit.key})'),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _reps,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Repetições'),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            '${Fmt.number(est, maxDecimals: 1)} ${unit.key}',
            style: t.displaySmall?.copyWith(color: AppColors.ember),
          ),
        ),
        Center(child: Text('1RM estimado (média)', style: t.bodySmall)),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.spaceEvenly,
          spacing: 16,
          runSpacing: 4,
          children: [
            Text('Epley: ${Fmt.number(epley, maxDecimals: 1)}', style: t.bodyMedium),
            Text('Brzycki: ${Fmt.number(brzycki, maxDecimals: 1)}', style: t.bodyMedium),
          ],
        ),
        if (r > 12) ...[
          const SizedBox(height: 10),
          Text('Acima de 12 reps a estimativa perde precisão.', style: t.bodySmall?.copyWith(color: AppColors.warning)),
        ],
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 8),
        Text('Cargas por repetição', style: t.labelMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final reps in [1, 3, 5, 8, 10, 12])
              Pill('$reps rep${reps > 1 ? 's' : ''}: ${Fmt.number((est * TrainingMath.percentForReps(reps) * 2).round() / 2)}'),
          ],
        ),
      ],
    );
  }
}

class _WarmupCalculator extends ConsumerStatefulWidget {
  const _WarmupCalculator();

  @override
  ConsumerState<_WarmupCalculator> createState() => _WarmupCalculatorState();
}

class _WarmupCalculatorState extends ConsumerState<_WarmupCalculator> {
  final _weight = TextEditingController(text: '100');

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(unitProvider);
    final bar = ref.watch(appSettingsProvider).barWeight;
    final t = Theme.of(context).textTheme;
    final w = Fmt.parseDecimal(_weight.text) ?? 0;
    final steps = TrainingMath.warmup(
      workingWeight: w,
      barWeight: bar,
      increment: unit == WeightUnit.kg ? 2.5 : 5,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Aquecimento', style: t.headlineSmall)),
            const HelpButton(
              title: 'Aquecimento',
              text: 'Antes das séries pesadas, faça estas séries mais leves para preparar músculos e articulações. '
                  'Coloque o peso que vai usar no treino e siga a lista de cima para baixo.',
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _weight,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Carga de trabalho (${unit.key})'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        if (steps.isEmpty)
          Text('Informe a carga de trabalho.', style: t.bodySmall)
        else
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.info.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                    child: Text('${i + 1}', style: t.labelLarge?.copyWith(color: AppColors.info)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: Text('${Fmt.number(steps[i].weight)} ${unit.key}', style: t.titleMedium)),
                  Text('× ${steps[i].reps}', style: t.titleMedium?.copyWith(color: AppColors.ember)),
                  const SizedBox(width: 12),
                  SizedBox(width: 44, child: Text('${(steps[i].percent * 100).round()}%', style: t.bodySmall, textAlign: TextAlign.right)),
                ],
              ),
            ),
        const SizedBox(height: 10),
        Text('Descanse 60–90 s entre as séries de aquecimento.', style: t.bodySmall),
      ],
    );
  }
}
