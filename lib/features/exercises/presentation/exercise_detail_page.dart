import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../progress/presentation/progress_providers.dart';
import '../../settings/data/profile_repository.dart';
import '../data/exercise_repository.dart';
import 'exercise_form.dart';
import 'exercise_picker.dart';

enum _Metric { e1rm, weight, volume }

/// Execução, músculos e evolução de um exercício.
class ExerciseDetailPage extends ConsumerStatefulWidget {
  const ExerciseDetailPage({super.key, required this.exerciseId});
  final String exerciseId;

  @override
  ConsumerState<ExerciseDetailPage> createState() => _ExerciseDetailPageState();
}

class _ExerciseDetailPageState extends ConsumerState<ExerciseDetailPage> {
  _Metric _metric = _Metric.e1rm;

  @override
  Widget build(BuildContext context) {
    final exercise = ref.watch(exerciseByIdProvider(widget.exerciseId));
    final series = ref.watch(exerciseSeriesProvider(widget.exerciseId));
    final stats = ref.watch(progressStatsProvider).value;
    final unit = ref.watch(unitProvider);
    final t = Theme.of(context).textTheme;
    final desktop = Responsive.isDesktop(context);

    return exercise.when(
      loading: () => const LoadingState(),
      error: (e, _) => const ErrorState(),
      data: (e) {
        if (e == null) {
          return EmptyState(
            icon: Icons.help_outline,
            title: 'Exercício não encontrado',
            message: 'Ele pode ter sido removido.',
            actionLabel: 'Voltar',
            onAction: () => context.go(Routes.exercises),
          );
        }
        final best = stats?.bestByExercise[e.id];
        final secondary = Labels.splitMuscles(e.secondaryMuscles);

        final info = ObsidianCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('EXECUÇÃO', style: t.labelSmall),
              const SizedBox(height: 10),
              Text(e.instructions.isEmpty ? 'Sem instruções cadastradas.' : e.instructions, style: t.bodyLarge),
              const SizedBox(height: 18),
              Text('MÚSCULOS', style: t.labelSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Pill(Labels.muscle(e.muscle), color: AppColors.muscleColors[e.muscle], icon: Icons.circle),
                  for (final m in secondary) Pill(Labels.muscle(m), color: AppColors.textSecondary),
                ],
              ),
              const SizedBox(height: 18),
              Text('EQUIPAMENTO', style: t.labelSmall),
              const SizedBox(height: 6),
              Text(Labels.equip(e.equipment), style: t.titleMedium),
              const SizedBox(height: 14),
              Text(
                'Sentiu dor durante a execução? Pare e procure um profissional de saúde.',
                style: t.bodySmall?.copyWith(fontStyle: FontStyle.italic),
              ),
            ],
          ),
        );

        final chart = ObsidianCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text('EVOLUÇÃO', style: t.labelSmall)),
                  SegmentedButton<_Metric>(
                    showSelectedIcon: false,
                    style: const ButtonStyle(visualDensity: VisualDensity.compact),
                    segments: const [
                      ButtonSegment(value: _Metric.e1rm, label: Text('1RM')),
                      ButtonSegment(value: _Metric.weight, label: Text('Carga')),
                      ButtonSegment(value: _Metric.volume, label: Text('Volume')),
                    ],
                    selected: {_metric},
                    onSelectionChanged: (s) => setState(() => _metric = s.first),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              series.when(
                loading: () => const SizedBox(height: 220, child: LoadingState()),
                error: (_, _) => const SizedBox(height: 220, child: ErrorState()),
                data: (points) => LavaLineChart(
                  unit: unit.key,
                  points: [
                    for (final p in points)
                      (
                        p.date,
                        Fmt.fromKg(
                          switch (_metric) {
                            _Metric.e1rm => p.bestE1rm,
                            _Metric.weight => p.maxWeight,
                            _Metric.volume => p.volume,
                          },
                          unit,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );

        return ListView(
          padding: Responsive.pagePadding(context),
          children: [
            PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    leading: IconButton(
                      onPressed: () => context.canPop() ? context.pop() : context.go(Routes.exercises),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    title: e.name,
                    subtitle: '${Labels.muscle(e.muscle)} · ${Labels.equip(e.equipment)}',
                    actions: [
                      if (e.isCustom) ...[
                        IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => showExerciseForm(context, existing: e)),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                          onPressed: () async {
                            final ok = await confirmDialog(context, title: 'Excluir exercício?', message: e.name, confirmLabel: 'Excluir', destructive: true);
                            if (ok) {
                              await ref.read(exerciseRepositoryProvider).deleteCustom(e.id);
                              if (context.mounted) context.go(Routes.exercises);
                            }
                          },
                        ),
                      ],
                      if (!desktop) MuscleDot(muscle: e.muscle),
                    ],
                  ),
                  ResponsiveGrid(
                    columns: Responsive.columns(context, mobile: 2, tablet: 4, desktop: 4),
                    children: [
                      StatTile(label: '1RM estimado', value: best == null ? '—' : Fmt.weight(best.maxOneRepMax, unit), icon: Icons.local_fire_department, accent: true),
                      StatTile(label: 'Carga máxima', value: best == null ? '—' : Fmt.weight(best.maxWeight, unit), icon: Icons.fitness_center, color: AppColors.sheen),
                      StatTile(label: 'Melhor série', value: best == null ? '—' : Fmt.tonnage(best.maxSetVolume, unit), icon: Icons.stacked_bar_chart, color: AppColors.info),
                      StatTile(label: 'Sessões', value: '${series.value?.length ?? 0}', icon: Icons.event_repeat, color: AppColors.success),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (desktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Expanded(flex: 3, child: chart), const SizedBox(width: 16), Expanded(flex: 2, child: info)],
                    )
                  else ...[
                    chart,
                    const SizedBox(height: 16),
                    info,
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
