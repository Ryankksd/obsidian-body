import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/charts.dart';
import '../../vulkan/presentation/vulkan_avatar.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../exercises/data/exercise_repository.dart';
import '../../exercises/presentation/exercise_picker.dart';
import '../../settings/data/profile_repository.dart';
import '../../workouts/data/session_repository.dart';
import '../domain/progress_stats.dart';
import 'muscle_heatmap.dart';
import 'progress_providers.dart';

class ProgressPage extends ConsumerWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(progressStatsProvider);
    return stats.when(
      loading: () => const LoadingState(label: 'Medindo o calor…'),
      error: (e, _) => ErrorState(onRetry: () => ref.invalidate(progressStatsProvider)),
      data: (s) => s.totalWorkouts == 0
          ? EmptyState(
              icon: Icons.insights_outlined,
              art: const VulkanAvatar(size: 120),
              title: 'Aqui você vê sua evolução',
              message: 'Depois do seu primeiro treino, esta tela mostra seus recordes, quanto peso você levantou '
                  'e quais músculos mais trabalhou. Bora começar?',
              actionLabel: 'Escolher um treino',
              onAction: () => context.go(Routes.workouts),
            )
          : _ProgressBody(stats: s),
    );
  }
}

class _ProgressBody extends ConsumerWidget {
  const _ProgressBody({required this.stats});
  final ProgressStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(unitProvider);
    final exercises = ref.watch(exerciseMapProvider).value ?? const {};
    final sets = ref.watch(allLoggedSetsProvider).value ?? const [];
    final stagnant = ProgressStats.stagnantExercises(sets);
    final t = Theme.of(context).textTheme;
    final desktop = Responsive.isDesktop(context);

    final kpis = ResponsiveGrid(
      columns: Responsive.columns(context, mobile: 2, tablet: 4, desktop: 4),
      children: [
        StatTile(label: 'Treinos', value: '${stats.totalWorkouts}', icon: Icons.fitness_center, color: AppColors.sheen, caption: '${stats.workoutsThisWeek} nesta semana'),
        StatTile(label: 'Sequência', value: '${stats.weeklyStreak} sem', icon: Icons.local_fire_department, accent: stats.weeklyStreak >= 2, caption: 'semanas seguidas'),
        StatTile(label: 'Recordes', value: '${stats.prEvents.length}', icon: Icons.emoji_events_outlined, color: AppColors.warning, caption: 'PRs detectados'),
        StatTile(label: 'Volume total', value: Fmt.tonnage(stats.totalVolume, unit), icon: Icons.stacked_bar_chart, color: AppColors.info, caption: '${stats.totalSets} séries'),
      ],
    );

    final volumeCard = ObsidianCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('VOLUME SEMANAL', style: t.labelSmall),
          const SizedBox(height: 4),
          Text(
            stats.weeks.isEmpty ? '—' : Fmt.tonnage(stats.weeks.last.volume, unit),
            style: t.headlineMedium,
          ),
          Text('esta semana', style: t.bodySmall),
          const SizedBox(height: 16),
          LavaBarChart(
            values: [for (final w in stats.weeks) Fmt.fromKg(w.volume, unit)],
            labels: [for (final w in stats.weeks) '${w.weekStart.day}/${w.weekStart.month}'],
            formatter: (v) => '${Fmt.number(v, maxDecimals: 0)} ${unit.key}',
          ),
        ],
      ),
    );

    final muscleSets = stats.setsByMuscleThisWeek.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final muscleCard = ObsidianCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('SÉRIES POR MÚSCULO · SEMANA', style: t.labelSmall),
          const SizedBox(height: 14),
          if (muscleSets.isEmpty)
            Text('Nenhuma série nesta semana ainda.', style: t.bodySmall)
          else
            for (final e in muscleSets.take(10))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(width: 108, child: Text(Labels.muscle(e.key), style: t.bodyMedium)),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (e.value / 20).clamp(0, 1),
                          minHeight: 8,
                          color: AppColors.heat((e.value / 20).clamp(0.15, 1)),
                          backgroundColor: AppColors.obsidian3,
                        ),
                      ),
                    ),
                    SizedBox(width: 44, child: Text(Fmt.number(e.value, maxDecimals: 1), style: t.titleSmall, textAlign: TextAlign.right)),
                  ],
                ),
              ),
          const SizedBox(height: 8),
          Text('Referência para hipertrofia: 10–20 séries por músculo/semana. Secundários contam meia série.', style: t.bodySmall),
        ],
      ),
    );

    final heatCard = ObsidianCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('MAPA DE CALOR · 7 DIAS', style: t.labelSmall),
          const SizedBox(height: 16),
          Semantics(label: MuscleHeatmap.describe(stats.muscleHeat), child: MuscleHeatmap(heat: stats.muscleHeat)),
        ],
      ),
    );

    final prCard = ObsidianCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('RECORDES RECENTES', style: t.labelSmall),
          const SizedBox(height: 10),
          if (stats.prEvents.isEmpty)
            Text('Nenhum recorde ainda. O primeiro está a uma série de distância.', style: t.bodySmall)
          else
            for (final pr in stats.prEvents.take(8))
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                onTap: () => context.go(Routes.exercise(pr.exerciseId)),
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: AppColors.lavaGradient,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [BoxShadow(color: AppColors.lava.withValues(alpha: 0.35), blurRadius: 10)],
                  ),
                  child: const Icon(Icons.local_fire_department, size: 20, color: Color(0xFF1A0A02)),
                ),
                title: Text(exercises[pr.exerciseId]?.name ?? 'Exercício', style: t.titleSmall),
                subtitle: Text('${Fmt.weight(pr.weight, unit)} × ${pr.reps} · ${pr.types.map((e) => e.label).join(', ')}'),
                trailing: Text(Fmt.dayMonth(pr.date), style: t.bodySmall),
              ),
        ],
      ),
    );

    final stagnantCard = stagnant.isEmpty
        ? null
        : ObsidianCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 18),
                    const SizedBox(width: 8),
                    Text('MAGMA PARADO', style: t.labelSmall?.copyWith(color: AppColors.warning)),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Sem melhora de 1RM estimado nas últimas 3 sessões:', style: t.bodyMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final id in stagnant.take(6))
                      ActionChip(
                        label: Text(exercises[id]?.name ?? id),
                        onPressed: () => context.go(Routes.exercise(id)),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () => context.go(Routes.vulkan),
                  icon: const Icon(Icons.local_fire_department, size: 18),
                  label: const Text('Pedir um plano ao Vulkan'),
                ),
              ],
            ),
          );

    final topExercises = stats.bestByExercise.entries.toList()
      ..sort((a, b) => b.value.maxOneRepMax.compareTo(a.value.maxOneRepMax));
    final bestCard = ObsidianCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('MELHORES MARCAS (1RM ESTIMADO)', style: t.labelSmall),
          const SizedBox(height: 10),
          for (final e in topExercises.take(8))
            InkWell(
              onTap: () => context.go(Routes.exercise(e.key)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    MuscleDot(muscle: exercises[e.key]?.muscle ?? 'cardio', size: 30),
                    const SizedBox(width: 12),
                    Expanded(child: Text(exercises[e.key]?.name ?? e.key, style: t.bodyMedium)),
                    Text(Fmt.weight(e.value.maxOneRepMax, unit), style: t.titleSmall?.copyWith(color: AppColors.ember)),
                  ],
                ),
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
                title: 'Progresso',
                subtitle: 'O calor que você acumulou',
                actions: [
                  TextButton.icon(
                    onPressed: () => context.go(Routes.history),
                    icon: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: const Text('Histórico'),
                  ),
                ],
              ),
              kpis,
              const SizedBox(height: 16),
              if (desktop) ...[
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [Expanded(flex: 3, child: volumeCard), const SizedBox(width: 16), Expanded(flex: 2, child: heatCard)],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Column(children: [muscleCard, if (stagnantCard != null) ...[const SizedBox(height: 16), stagnantCard]])),
                    const SizedBox(width: 16),
                    Expanded(child: prCard),
                    const SizedBox(width: 16),
                    Expanded(child: bestCard),
                  ],
                ),
              ] else ...[
                volumeCard,
                const SizedBox(height: 16),
                heatCard,
                const SizedBox(height: 16),
                if (stagnantCard != null) ...[stagnantCard, const SizedBox(height: 16)],
                prCard,
                const SizedBox(height: 16),
                muscleCard,
                const SizedBox(height: 16),
                bestCard,
              ],
            ],
          ),
        ),
      ],
    );
  }
}
