import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../data/routine_repository.dart';
import '../domain/starter_plans.dart';

/// "Fichas prontas": um toque e a ficha já fica pronta para treinar.
class StarterPlansSection extends ConsumerWidget {
  const StarterPlansSection({super.key, this.highlight = false});

  /// Mostra o texto de boas-vindas (quando ainda não há nenhuma ficha).
  final bool highlight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('FICHAS PRONTAS', style: t.labelSmall)),
            const HelpButton(
              title: 'Fichas prontas',
              text:
                  'Uma ficha é a lista de exercícios de cada dia de treino. '
                  'Escolha uma pronta, toque em "Usar esta ficha" e ela aparece aqui embaixo. '
                  'Depois é só tocar em "Iniciar treino". Você pode editar tudo quando quiser.',
            ),
          ],
        ),
        if (highlight) ...[
          const SizedBox(height: 4),
          Text('Não sabe por onde começar? Escolha uma destas. Dá para mudar depois.', style: t.bodySmall),
        ],
        const SizedBox(height: 10),
        ResponsiveGrid(
          columns: Responsive.columns(context, mobile: 1, tablet: 2, desktop: 4),
          children: [for (final p in kStarterPlans) _StarterCard(plan: p)],
        ),
      ],
    );
  }
}

class _StarterCard extends ConsumerWidget {
  const _StarterCard({required this.plan});
  final StarterPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final beginner = plan.level == 'Iniciante';
    return ObsidianCard(
      onTap: () => showStarterPlanPreview(context, ref, plan),
      tint: beginner ? AppColors.success : AppColors.sheen,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Pill(plan.level, color: beginner ? AppColors.success : AppColors.sheen),
              Pill(plan.where, color: AppColors.textSecondary),
            ],
          ),
          const SizedBox(height: 10),
          Text(plan.plan.name, style: t.titleMedium),
          const SizedBox(height: 4),
          Text(
            '${plan.frequency} · ${plan.plan.workouts.length} ${plan.plan.workouts.length == 1 ? 'treino' : 'treinos'}',
            style: t.bodySmall,
          ),
        ],
      ),
    );
  }
}

Future<void> showStarterPlanPreview(BuildContext context, WidgetRef ref, StarterPlan plan) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final t = Theme.of(ctx).textTheme;
      return AlertDialog(
        title: Text(plan.plan.name),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(plan.plan.description, style: t.bodyMedium),
                const SizedBox(height: 12),
                Text(
                  '${plan.level} · ${plan.frequency} · ${plan.where}',
                  style: t.labelMedium?.copyWith(color: AppColors.ember),
                ),
                for (final w in plan.plan.workouts) ...[
                  const SizedBox(height: 14),
                  Text(w.name, style: t.titleSmall),
                  const SizedBox(height: 4),
                  for (final e in w.exercises)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        '• ${e.name} — ${e.sets} séries de ${e.name.startsWith('Prancha') ? '${e.reps} segundos' : e.reps}',
                        style: t.bodySmall,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Voltar')),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: const Text('Usar esta ficha'),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final messenger = ScaffoldMessenger.of(context);
              final router = GoRouter.of(context);
              final repo = ref.read(routineRepositoryProvider);
              // Aberta pela folha de fichas prontas: fecha a folha também.
              if (ModalRoute.of(context) is ModalBottomSheetRoute) Navigator.of(context).pop();
              await repo.savePlan(plan.plan, byAi: false);
              messenger.showSnackBar(SnackBar(content: Text('"${plan.plan.name}" adicionada às suas fichas.')));
              router.go(Routes.workouts);
            },
          ),
        ],
      );
    },
  );
}

/// Abre as fichas prontas sob demanda (botão no topo de Treinos).
Future<void> showStarterPlansSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: SingleChildScrollView(child: const StarterPlansSection()),
      ),
    ),
  );
}
