import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../exercises/data/exercise_repository.dart';
import '../../exercises/presentation/exercise_picker.dart';
import '../../settings/data/profile_repository.dart';
import '../data/session_repository.dart';
import '../domain/training_math.dart';
import '../domain/training_models.dart';
import 'session_providers.dart';

class SessionDetailPage extends ConsumerWidget {
  const SessionDetailPage({super.key, required this.sessionId});
  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(sessionViewProvider(sessionId));
    final exercises = ref.watch(exerciseMapProvider).value ?? const {};
    final unit = ref.watch(unitProvider);
    final t = Theme.of(context).textTheme;

    return view.when(
      loading: () => const LoadingState(),
      error: (e, _) => const ErrorState(),
      data: (v) {
        if (v == null) {
          return EmptyState(
            icon: Icons.delete_outline,
            title: 'Treino não encontrado',
            message: 'Ele pode ter sido excluído.',
            actionLabel: 'Voltar ao histórico',
            onAction: () => context.go(Routes.history),
          );
        }
        final done = v.blocks.map((b) => ExerciseBlock(exerciseId: b.exerciseId, order: b.order, sets: b.sets.where((s) => s.done).toList())).where((b) => b.sets.isNotEmpty).toList();
        return ListView(
          padding: Responsive.pagePadding(context),
          children: [
            PageBody(
              maxWidth: 900,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    leading: IconButton(onPressed: () => context.go(Routes.history), icon: const Icon(Icons.arrow_back)),
                    title: v.session.name,
                    subtitle: '${Fmt.full(v.session.startedAt)} · ${Fmt.time(v.session.startedAt)}',
                    actions: [
                      IconButton(
                        tooltip: 'Excluir treino',
                        icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                        onPressed: () async {
                          final ok = await confirmDialog(context, title: 'Excluir treino?', message: 'Esta ação remove o treino do histórico e das estatísticas.', confirmLabel: 'Excluir', destructive: true);
                          if (ok) {
                            await ref.read(sessionRepositoryProvider).deleteSession(sessionId);
                            if (context.mounted) context.go(Routes.history);
                          }
                        },
                      ),
                    ],
                  ),
                  ResponsiveGrid(
                    columns: Responsive.columns(context, mobile: 3, tablet: 3, desktop: 3),
                    children: [
                      StatTile(label: 'Duração', value: Fmt.durationHuman(v.duration), icon: Icons.timer_outlined, color: AppColors.sheen),
                      StatTile(label: 'Séries', value: '${v.doneSets}', icon: Icons.format_list_numbered, color: AppColors.info),
                      StatTile(label: 'Volume', value: Fmt.tonnage(v.volume, unit), icon: Icons.stacked_bar_chart, accent: true),
                    ],
                  ),
                  if (v.session.notes.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    ObsidianCard(child: Text('"${v.session.notes}"', style: t.bodyMedium?.copyWith(fontStyle: FontStyle.italic))),
                  ],
                  const SizedBox(height: 16),
                  for (final b in done) ...[
                    ObsidianCard(
                      onTap: () => context.go(Routes.exercise(b.exerciseId)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              MuscleDot(muscle: exercises[b.exerciseId]?.muscle ?? 'cardio', size: 32),
                              const SizedBox(width: 10),
                              Expanded(child: Text(exercises[b.exerciseId]?.name ?? 'Exercício', style: t.titleMedium)),
                              Text(
                                '1RM ≈ ${Fmt.weight(b.sets.map((s) => TrainingMath.estimateOneRepMax(s.weight, s.reps)).reduce((a, c) => a > c ? a : c), unit)}',
                                style: t.labelMedium?.copyWith(color: AppColors.ember),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (var i = 0; i < b.sets.length; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 34,
                                    child: Text(
                                      SetType.fromKey(b.sets[i].setType) == SetType.normal ? '${i + 1}' : SetType.fromKey(b.sets[i].setType).badge,
                                      style: t.labelLarge,
                                    ),
                                  ),
                                  Text('${Fmt.weight(b.sets[i].weight, unit)} × ${b.sets[i].reps}', style: t.bodyLarge),
                                  if (b.sets[i].rpe != null) ...[const SizedBox(width: 10), Pill('RPE ${Fmt.number(b.sets[i].rpe!)}')],
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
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
