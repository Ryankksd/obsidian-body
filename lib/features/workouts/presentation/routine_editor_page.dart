import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../../data/db/app_database.dart';
import '../../exercises/data/exercise_repository.dart';
import '../../exercises/presentation/exercise_picker.dart';
import '../../settings/data/profile_repository.dart';
import '../data/routine_repository.dart';
import '../domain/training_models.dart';
import 'workouts_page.dart';

/// Editor de ficha: treinos (A/B/C…), exercícios e séries planejadas com
/// reps, carga, RPE/RIR e tipo de série.
class RoutineEditorPage extends ConsumerWidget {
  const RoutineEditorPage({super.key, required this.routineId});
  final String routineId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(routineDetailProvider(routineId));
    final repo = ref.read(routineRepositoryProvider);

    return detail.when(
      loading: () => const LoadingState(),
      error: (e, _) => ErrorState(onRetry: () => ref.invalidate(routinesProvider)),
      data: (d) {
        if (d == null) {
          return EmptyState(
            icon: Icons.delete_outline,
            title: 'Ficha não encontrada',
            message: 'Ela pode ter sido excluída.',
            actionLabel: 'Voltar',
            onAction: () => context.go(Routes.workouts),
          );
        }
        return ListView(
          padding: Responsive.pagePadding(context),
          children: [
            PageBody(
              maxWidth: 980,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    leading: IconButton(onPressed: () => context.go(Routes.workouts), icon: const Icon(Icons.arrow_back)),
                    title: d.routine.name,
                    subtitle: d.routine.description.isEmpty ? 'Toque no lápis para renomear' : d.routine.description,
                    actions: [
                      IconButton(
                        tooltip: 'Renomear',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () async {
                          final name = await promptText(context, title: 'Renomear ficha', label: 'Nome', initial: d.routine.name);
                          if (name != null && name.trim().isNotEmpty) await repo.updateRoutine(routineId, name: name);
                        },
                      ),
                      IconButton(
                        tooltip: 'Excluir ficha',
                        icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                        onPressed: () async {
                          final ok = await confirmDialog(
                            context,
                            title: 'Excluir ficha?',
                            message: 'O histórico dos treinos já feitos continua salvo.',
                            confirmLabel: 'Excluir',
                            destructive: true,
                          );
                          if (ok) {
                            await repo.deleteRoutine(routineId);
                            if (context.mounted) context.go(Routes.workouts);
                          }
                        },
                      ),
                    ],
                  ),
                  for (final t in d.templates) ...[
                    _TemplateEditor(detail: t),
                    const SizedBox(height: 18),
                  ],
                  OutlinedButton.icon(
                    onPressed: () async {
                      final letter = String.fromCharCode(65 + d.templates.length);
                      final name = await promptText(context, title: 'Novo treino', label: 'Nome', initial: 'Treino $letter');
                      if (name != null && name.trim().isNotEmpty) await repo.addTemplate(routineId, name);
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Adicionar treino (dia)'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TemplateEditor extends ConsumerWidget {
  const _TemplateEditor({required this.detail});
  final TemplateDetail detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(routineRepositoryProvider);
    final exercises = ref.watch(exerciseMapProvider).value ?? const {};
    final t = Theme.of(context).textTheme;
    return ObsidianCard(
      padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(detail.template.name, style: t.headlineSmall)),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'rename') {
                    final name = await promptText(context, title: 'Renomear treino', label: 'Nome', initial: detail.template.name);
                    if (name != null && name.trim().isNotEmpty) await repo.renameTemplate(detail.template.id, name);
                  } else if (v == 'delete') {
                    final ok = await confirmDialog(context, title: 'Excluir treino?', message: detail.template.name, confirmLabel: 'Excluir', destructive: true);
                    if (ok) await repo.deleteTemplate(detail.template.id);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Renomear')),
                  PopupMenuItem(value: 'delete', child: Text('Excluir treino')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (detail.exercises.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('Nenhum exercício. Adicione abaixo.', style: t.bodySmall),
            ),
          for (var i = 0; i < detail.exercises.length; i++)
            _PlannedExercise(
              entry: detail.exercises[i],
              exercise: exercises[detail.exercises[i].exerciseId],
              onMoveUp: i == 0
                  ? null
                  : () {
                      final ids = detail.exercises.map((e) => e.id).toList();
                      final tmp = ids[i - 1];
                      ids[i - 1] = ids[i];
                      ids[i] = tmp;
                      repo.reorderTemplateExercises(ids);
                    },
            ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                final id = await pickExercise(context);
                if (id != null) await repo.addExerciseToTemplate(detail.template.id, id);
              },
              icon: const Icon(Icons.add),
              label: const Text('Adicionar exercício'),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlannedExercise extends ConsumerWidget {
  const _PlannedExercise({required this.entry, required this.exercise, this.onMoveUp});
  final TemplateExercise entry;
  final Exercise? exercise;
  final VoidCallback? onMoveUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(routineRepositoryProvider);
    final unit = ref.watch(unitProvider);
    final sets = PlannedSet.listFromJson(entry.setsJson);
    final t = Theme.of(context).textTheme;

    void save(List<PlannedSet> next) => repo.updateTemplateExercise(entry.id, sets: next);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              MuscleDot(muscle: exercise?.muscle ?? 'cardio', size: 32),
              const SizedBox(width: 10),
              Expanded(child: Text(exercise?.name ?? 'Exercício removido', style: t.titleMedium)),
              if (onMoveUp != null)
                IconButton(tooltip: 'Subir', icon: const Icon(Icons.arrow_upward, size: 18), onPressed: onMoveUp),
              IconButton(
                tooltip: 'Remover',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => repo.removeTemplateExercise(entry.id),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const SizedBox(width: 34, child: Text('Série', style: TextStyle(fontSize: 11))),
              Expanded(flex: 3, child: Text('Tipo', style: t.labelSmall)),
              Expanded(flex: 2, child: Text('Reps', style: t.labelSmall)),
              Expanded(flex: 3, child: Text('Carga (${unit.key})', style: t.labelSmall)),
              Expanded(flex: 2, child: Text('RPE', style: t.labelSmall)),
              const SizedBox(width: 40),
            ],
          ),
          for (var i = 0; i < sets.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  SizedBox(width: 34, child: Text('${i + 1}', style: t.titleSmall)),
                  Expanded(
                    flex: 3,
                    child: SetTypeSelector(
                      value: sets[i].type,
                      onChanged: (v) => save([...sets]..[i] = sets[i].copyWith(type: v)),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: CompactNumberField(
                      initial: '${sets[i].reps}',
                      onChanged: (v) {
                        final n = int.tryParse(v);
                        if (n != null) save([...sets]..[i] = sets[i].copyWith(reps: n));
                      },
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: CompactNumberField(
                      initial: sets[i].weight == 0 ? '' : Fmt.weight(sets[i].weight, unit, withUnit: false),
                      hint: 'auto',
                      decimal: true,
                      onChanged: (v) {
                        final n = Fmt.parseDecimal(v);
                        save([...sets]..[i] = sets[i].copyWith(weight: n == null ? 0 : Fmt.toKg(n, unit)));
                      },
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: CompactNumberField(
                      initial: sets[i].rpe == null ? '' : Fmt.number(sets[i].rpe!),
                      hint: '–',
                      decimal: true,
                      onChanged: (v) {
                        final n = Fmt.parseDecimal(v);
                        final list = [...sets];
                        list[i] = PlannedSet(
                          type: sets[i].type,
                          reps: sets[i].reps,
                          weight: sets[i].weight,
                          rpe: n?.clamp(1, 10).toDouble(),
                          rir: sets[i].rir,
                          restSeconds: sets[i].restSeconds,
                        );
                        save(list);
                      },
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    child: IconButton(
                      icon: const Icon(Icons.remove_circle_outline, size: 18),
                      onPressed: sets.length <= 1 ? null : () => save([...sets]..removeAt(i)),
                    ),
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => save([...sets, sets.isEmpty ? const PlannedSet() : sets.last]),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Série'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Seletor compacto de tipo de série.
class SetTypeSelector extends StatelessWidget {
  const SetTypeSelector({super.key, required this.value, required this.onChanged});
  final SetType value;
  final ValueChanged<SetType> onChanged;

  static Color colorFor(SetType t) => switch (t) {
        SetType.warmup => AppColors.info,
        SetType.normal => AppColors.textSecondary,
        SetType.dropSet => AppColors.sheen,
        SetType.failure => AppColors.danger,
      };

  @override
  Widget build(BuildContext context) => PopupMenuButton<SetType>(
        initialValue: value,
        onSelected: onChanged,
        tooltip: 'Tipo de série',
        itemBuilder: (_) => [
          for (final t in SetType.values)
            PopupMenuItem(value: t, child: Row(children: [Icon(Icons.circle, size: 10, color: colorFor(t)), const SizedBox(width: 10), Text(t.label)])),
        ],
        child: Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Pill(value.label, color: colorFor(value)),
        ),
      );
}

/// Campo numérico compacto que salva ao perder o foco/enviar.
class CompactNumberField extends StatefulWidget {
  const CompactNumberField({super.key, required this.initial, required this.onChanged, this.hint, this.decimal = false});
  final String initial;
  final ValueChanged<String> onChanged;
  final String? hint;
  final bool decimal;

  @override
  State<CompactNumberField> createState() => _CompactNumberFieldState();
}

class _CompactNumberFieldState extends State<CompactNumberField> {
  late final _c = TextEditingController(text: widget.initial);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _c.text != widget.initial) widget.onChanged(_c.text);
    });
  }

  @override
  void didUpdateWidget(CompactNumberField old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && widget.initial != _c.text) _c.text = widget.initial;
  }

  @override
  void dispose() {
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: TextField(
          controller: _c,
          focusNode: _focus,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.numberWithOptions(decimal: widget.decimal),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(widget.decimal ? r'[0-9.,]' : r'[0-9]'))],
          style: Theme.of(context).textTheme.titleSmall,
          onSubmitted: widget.onChanged,
          decoration: InputDecoration(
            isDense: true,
            hintText: widget.hint,
            contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          ),
        ),
      );
}
