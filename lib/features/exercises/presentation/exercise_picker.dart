import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../../data/db/app_database.dart';
import '../data/exercise_repository.dart';
import 'exercise_form.dart';

final _pickerFilterProvider = NotifierProvider.autoDispose<_PickerFilter, ExerciseFilter>(_PickerFilter.new);

class _PickerFilter extends Notifier<ExerciseFilter> {
  @override
  ExerciseFilter build() => const ExerciseFilter();
  void set(ExerciseFilter f) => state = f;
}

final _pickerResultsProvider = StreamProvider.autoDispose<List<Exercise>>(
  (ref) => ref.watch(exerciseRepositoryProvider).watch(ref.watch(_pickerFilterProvider)),
);

/// Abre o seletor de exercício (bottom sheet no celular, diálogo no desktop).
Future<String?> pickExercise(BuildContext context) {
  if (Responsive.isDesktop(context)) {
    return showDialog<String>(
      context: context,
      builder: (_) => const Dialog(
        insetPadding: EdgeInsets.all(40),
        child: SizedBox(width: 640, height: 720, child: _ExercisePicker()),
      ),
    );
  }
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const FractionallySizedBox(heightFactor: 0.92, child: _ExercisePicker()),
  );
}

class _ExercisePicker extends ConsumerWidget {
  const _ExercisePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(_pickerFilterProvider);
    final results = ref.watch(_pickerResultsProvider);
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text('Adicionar exercício', style: t.headlineSmall)),
              TextButton.icon(
                onPressed: () async {
                  final id = await showExerciseForm(context);
                  if (id != null && context.mounted) Navigator.pop(context, id);
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Criar'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            autofocus: Responsive.isDesktop(context),
            decoration: const InputDecoration(hintText: 'Buscar exercício…', prefixIcon: Icon(Icons.search)),
            onChanged: (v) => ref.read(_pickerFilterProvider.notifier).set(filter.copyWith(query: v)),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ChoiceChip(
                  label: const Text('Todos'),
                  selected: filter.muscle == null,
                  onSelected: (_) => ref.read(_pickerFilterProvider.notifier).set(filter.copyWith(clearMuscle: true)),
                ),
                for (final m in Labels.muscles.entries) ...[
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: Text(m.value),
                    selected: filter.muscle == m.key,
                    onSelected: (_) => ref.read(_pickerFilterProvider.notifier).set(filter.copyWith(muscle: m.key)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: results.when(
              loading: () => const LoadingState(),
              error: (e, _) => const ErrorState(),
              data: (list) => list.isEmpty
                  ? const EmptyState(
                      icon: Icons.search_off,
                      title: 'Nada encontrado',
                      message: 'Tente outro termo ou crie um exercício próprio.',
                      compact: true,
                    )
                  : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final e = list[i];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                          leading: MuscleDot(muscle: e.muscle),
                          title: Text(e.name),
                          subtitle: Text('${Labels.muscle(e.muscle)} · ${Labels.equip(e.equipment)}'),
                          trailing: const Icon(Icons.add_circle_outline, color: AppColors.ember),
                          onTap: () => Navigator.pop(context, e.id),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Indicador colorido do grupo muscular.
class MuscleDot extends StatelessWidget {
  const MuscleDot({super.key, required this.muscle, this.size = 40});
  final String muscle;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.muscleColors[muscle] ?? AppColors.textSecondary;
    final label = Labels.muscle(muscle);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: c.withValues(alpha: 0.35)),
      ),
      child: Center(
        child: Text(
          label.substring(0, label.length >= 2 ? 2 : label.length).toUpperCase(),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(color: c, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
