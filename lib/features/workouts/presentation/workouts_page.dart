import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../exercises/data/exercise_repository.dart';
import '../data/routine_repository.dart';
import '../data/session_repository.dart';
import 'session_providers.dart';
import 'starter_plans_section.dart';

/// Fichas e início de treino.
class WorkoutsPage extends ConsumerWidget {
  const WorkoutsPage({super.key});

  Future<void> _start(BuildContext context, WidgetRef ref, {String? templateId}) async {
    final active = ref.read(activeSessionProvider).value;
    if (active != null && templateId != null && active.session.templateId != templateId) {
      final go = await confirmDialog(
        context,
        title: 'Treino em andamento',
        message: 'Você já tem "${active.session.name}" em andamento. Quer voltar para ele?',
        confirmLabel: 'Voltar ao treino',
      );
      if (go && context.mounted) context.go(Routes.session);
      return;
    }
    await ref.read(sessionRepositoryProvider).start(templateId: templateId);
    if (context.mounted) context.go(Routes.session);
  }

  Future<void> _newRoutine(BuildContext context, WidgetRef ref) async {
    final name = await promptText(context, title: 'Nova ficha', label: 'Nome (ex.: ABC, Push Pull Legs)');
    if (name == null || name.trim().isEmpty) return;
    final repo = ref.read(routineRepositoryProvider);
    final id = await repo.createRoutine(name);
    await repo.addTemplate(id, 'Treino A');
    if (context.mounted) context.go(Routes.routine(id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(routinesProvider);
    final exercises = ref.watch(exerciseMapProvider).value ?? const {};
    final cols = Responsive.columns(context, mobile: 1, tablet: 2, desktop: 2);

    return ListView(
      padding: Responsive.pagePadding(context),
      children: [
        PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'Treinos',
                subtitle: 'Suas fichas de treino',
                actions: [
                  IconButton.filledTonal(
                    tooltip: 'Fichas prontas',
                    onPressed: () => showStarterPlansSheet(context),
                    icon: const Icon(Icons.auto_awesome_motion_outlined),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Nova ficha',
                    onPressed: () => _newRoutine(context, ref),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              ObsidianCard(
                glow: true,
                onTap: () => _start(context, ref),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(gradient: AppColors.lavaGradient, borderRadius: BorderRadius.circular(14)),
                      child: const Icon(Icons.bolt, color: Color(0xFF1A0A02)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Treino livre', style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 2),
                          Text('Comece vazio e adicione exercícios na hora', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    const Icon(Icons.play_arrow_rounded, color: AppColors.ember),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              routines.when(
                loading: () => const Padding(padding: EdgeInsets.all(40), child: LoadingState()),
                error: (e, _) => ErrorState(onRetry: () => ref.invalidate(routinesProvider)),
                data: (list) {
                  if (list.isEmpty) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const StarterPlansSection(highlight: true),
                        const SizedBox(height: 20),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _newRoutine(context, ref),
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Montar minha própria ficha'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => context.go(Routes.vulkan),
                              icon: const Icon(Icons.local_fire_department_outlined),
                              label: const Text('Pedir uma ficha ao Vulkan'),
                            ),
                          ],
                        ),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final r in list) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12, top: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(child: Text(r.routine.name, style: Theme.of(context).textTheme.headlineSmall)),
                                        if (r.routine.createdByAi) ...[
                                          const SizedBox(width: 8),
                                          const Pill('Vulkan', color: AppColors.lava, icon: Icons.local_fire_department),
                                        ],
                                      ],
                                    ),
                                    if (r.routine.description.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      ExpandableText(r.routine.description, maxLines: 2),
                                    ],
                                  ],
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => context.go(Routes.routine(r.routine.id)),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Editar'),
                              ),
                            ],
                          ),
                        ),
                        if (r.templates.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: Text('Ficha vazia — toque em Editar para adicionar treinos.', style: Theme.of(context).textTheme.bodySmall),
                          )
                        else
                          ResponsiveGrid(
                            columns: cols,
                            children: [
                              for (final t in r.templates)
                                _TemplateCard(
                                  detail: t,
                                  exerciseNames: [for (final e in t.exercises) exercises[e.exerciseId]?.name ?? 'Exercício'],
                                  onStart: () => _start(context, ref, templateId: t.template.id),
                                ),
                            ],
                          ),
                        const SizedBox(height: 28),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({required this.detail, required this.exerciseNames, required this.onStart});
  final TemplateDetail detail;
  final List<String> exerciseNames;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ObsidianCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(detail.template.name, style: t.titleLarge)),
              Pill('${detail.exercises.length} exercícios · ${detail.totalSets} séries'),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            exerciseNames.isEmpty ? 'Sem exercícios' : exerciseNames.join(' · '),
            style: t.bodySmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 16),
          LavaButton(label: 'Iniciar treino', icon: Icons.play_arrow_rounded, compact: true, onPressed: detail.exercises.isEmpty ? null : onStart),
        ],
      ),
    );
  }
}

/// Diálogo de texto simples reutilizável.
Future<String?> promptText(BuildContext context, {required String title, required String label, String initial = ''}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: label),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Salvar')),
      ],
    ),
  );
}
