import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../body/data/body_repository.dart';
import '../../vulkan/data/vulkan_repository.dart';
import '../../workouts/data/routine_repository.dart';
import '../../workouts/data/session_repository.dart';

const kFirstStepsHiddenKey = 'first_steps_hidden';

class FirstStep {
  const FirstStep(this.title, this.subtitle, this.icon, this.route, {required this.done});
  final String title;
  final String subtitle;
  final IconData icon;
  final String route;
  final bool done;
}

/// Passos sugeridos para quem acabou de chegar. Cada um se marca sozinho.
final firstStepsProvider = Provider<List<FirstStep>?>((ref) {
  final routines = ref.watch(routinesProvider).value;
  final history = ref.watch(sessionHistoryProvider).value;
  final measures = ref.watch(measurementsProvider).value;
  final chats = ref.watch(vulkanConversationsProvider).value;
  if (routines == null || history == null) return null;
  return [
    FirstStep(
      'Escolha uma ficha de treino',
      'Tem fichas prontas para iniciantes',
      Icons.view_list_outlined,
      Routes.workouts,
      done: routines.isNotEmpty,
    ),
    FirstStep(
      'Faça seu primeiro treino',
      'Marque cada série quando terminar',
      Icons.play_arrow_rounded,
      Routes.workouts,
      done: history.isNotEmpty,
    ),
    FirstStep(
      'Anote seu peso',
      'Para ver sua evolução com o tempo',
      Icons.monitor_weight_outlined,
      Routes.body,
      done: (measures ?? const []).isNotEmpty,
    ),
    FirstStep(
      'Tire uma dúvida com o Vulkan',
      'Seu treinador responde na hora',
      Icons.local_fire_department_outlined,
      Routes.vulkan,
      done: (chats ?? const []).isNotEmpty,
    ),
  ];
});

class FirstStepsCard extends ConsumerStatefulWidget {
  const FirstStepsCard({super.key});

  @override
  ConsumerState<FirstStepsCard> createState() => _FirstStepsCardState();
}

class _FirstStepsCardState extends ConsumerState<FirstStepsCard> {
  late bool _hidden = ref.read(sharedPreferencesProvider).getBool(kFirstStepsHiddenKey) ?? false;

  Future<void> _hide() async {
    setState(() => _hidden = true);
    await ref.read(sharedPreferencesProvider).setBool(kFirstStepsHiddenKey, true);
  }

  @override
  Widget build(BuildContext context) {
    final steps = ref.watch(firstStepsProvider);
    if (_hidden || steps == null) return const SizedBox.shrink();
    final done = steps.where((s) => s.done).length;
    if (done == steps.length) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: ObsidianCard(
        tint: AppColors.success,
        padding: const EdgeInsets.fromLTRB(18, 14, 8, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('PRIMEIROS PASSOS', style: t.labelSmall?.copyWith(color: AppColors.success)),
                      const SizedBox(height: 2),
                      Text('$done de ${steps.length} feitos', style: t.titleMedium),
                    ],
                  ),
                ),
                TextButton(onPressed: _hide, child: const Text('Esconder')),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: done / steps.length,
                  minHeight: 6,
                  color: AppColors.success,
                  backgroundColor: AppColors.obsidian3,
                ),
              ),
            ),
            const SizedBox(height: 6),
            for (final s in steps)
              ListTile(
                contentPadding: const EdgeInsets.only(left: 0, right: 4),
                dense: true,
                onTap: s.done ? null : () => context.go(s.route),
                leading: Icon(
                  s.done ? Icons.check_circle : s.icon,
                  color: s.done ? AppColors.success : AppColors.ember,
                ),
                title: Text(
                  s.title,
                  style: t.titleSmall?.copyWith(
                    decoration: s.done ? TextDecoration.lineThrough : null,
                    color: s.done ? AppColors.textMuted : null,
                  ),
                ),
                subtitle: s.done ? null : Text(s.subtitle, style: t.bodySmall),
                trailing: s.done ? null : const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}
