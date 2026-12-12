import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../data/exercise_repository.dart';
import 'exercise_form.dart';
import 'exercise_picker.dart';

/// Biblioteca de exercícios com busca e filtros.
class ExercisesPage extends ConsumerWidget {
  const ExercisesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(exerciseFilterProvider);
    final results = ref.watch(filteredExercisesProvider);
    final notifier = ref.read(exerciseFilterProvider.notifier);
    final t = Theme.of(context).textTheme;
    final cols = Responsive.columns(context, mobile: 1, tablet: 2, desktop: 3);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: Responsive.pagePadding(context).copyWith(bottom: 0),
          sliver: SliverToBoxAdapter(
            child: PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    title: 'Exercícios',
                    subtitle: results.hasValue ? '${results.value!.length} exercícios na biblioteca' : 'Biblioteca',
                    actions: [
                      FilledButton.icon(
                        onPressed: () => showExerciseForm(context),
                        icon: const Icon(Icons.add),
                        label: const Text('Criar'),
                      ),
                    ],
                  ),
                  TextField(
                    decoration: const InputDecoration(hintText: 'Buscar por nome, músculo ou equipamento…', prefixIcon: Icon(Icons.search)),
                    onChanged: (v) => notifier.set(filter.copyWith(query: v)),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          label: const Text('Todos os músculos'),
                          selected: filter.muscle == null,
                          onSelected: (_) => notifier.set(filter.copyWith(clearMuscle: true)),
                        ),
                        for (final m in Labels.muscles.entries) ...[
                          const SizedBox(width: 6),
                          ChoiceChip(
                            label: Text(m.value),
                            selected: filter.muscle == m.key,
                            onSelected: (_) => notifier.set(filter.copyWith(muscle: m.key)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        FilterChip(
                          label: const Text('Meus exercícios'),
                          selected: filter.onlyCustom,
                          onSelected: (v) => notifier.set(filter.copyWith(onlyCustom: v)),
                        ),
                        const SizedBox(width: 6),
                        for (final e in Labels.equipment.entries) ...[
                          ChoiceChip(
                            label: Text(e.value),
                            selected: filter.equipment == e.key,
                            onSelected: (sel) => notifier.set(sel ? filter.copyWith(equipment: e.key) : filter.copyWith(clearEquipment: true)),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
        results.when(
          loading: () => const SliverFillRemaining(child: LoadingState()),
          error: (e, _) => SliverFillRemaining(child: ErrorState(onRetry: () => ref.invalidate(filteredExercisesProvider))),
          data: (list) {
            if (list.isEmpty) {
              return SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.search_off,
                  title: 'Nenhum exercício',
                  message: 'Ajuste os filtros ou crie um exercício próprio.',
                  actionLabel: 'Criar exercício',
                  onAction: () => showExerciseForm(context),
                ),
              );
            }
            return SliverPadding(
              padding: Responsive.pagePadding(context).copyWith(top: 0),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisExtent: 82,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 10,
                ),
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final e = list[i];
                  return ObsidianCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    onTap: () => context.go(Routes.exercise(e.id)),
                    child: Row(
                      children: [
                        MuscleDot(muscle: e.muscle),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.name, style: t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 2),
                              Text('${Labels.muscle(e.muscle)} · ${Labels.equip(e.equipment)}', style: t.bodySmall, maxLines: 1),
                            ],
                          ),
                        ),
                        if (e.isCustom) const Pill('Meu', color: AppColors.sheen),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}
