import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/obsidian_logo.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../exercises/data/exercise_repository.dart';
import '../../nutrition/data/nutrition_repository.dart';
import '../../progress/domain/progress_stats.dart';
import '../../progress/presentation/progress_providers.dart';
import '../../settings/data/profile_repository.dart';
import '../../vulkan/presentation/vulkan_avatar.dart';
import '../../workouts/data/routine_repository.dart';
import '../../workouts/data/session_repository.dart';
import '../../workouts/presentation/session_providers.dart';
import 'app_tour.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  static String greeting(DateTime now) {
    final h = now.hour;
    if (h < 5) return 'Madrugada de forja';
    if (h < 12) return 'Bom dia';
    if (h < 18) return 'Boa tarde';
    return 'Boa noite';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final profile = ref.watch(profileProvider).value;
    final stats = ref.watch(progressStatsProvider).value ?? ProgressStats.empty;
    final unit = ref.watch(unitProvider);
    final active = ref.watch(activeSessionProvider).value;
    final routines = ref.watch(routinesProvider).value ?? const [];
    final history = ref.watch(sessionHistoryProvider).value ?? const [];
    final exercises = ref.watch(exerciseMapProvider).value ?? const {};
    final nutrition = ref.watch(todayNutritionProvider).value;
    final achievements = ref.watch(achievementsProvider);
    final t = Theme.of(context).textTheme;
    final desktop = Responsive.isDesktop(context);
    final name = (profile?.name.isNotEmpty ?? false) ? profile!.name : (user?.name ?? '');

    // Próximo treino sugerido: o template seguinte ao último feito.
    final allTemplates = [for (final r in routines) ...r.templates];
    var nextTemplate = allTemplates.isEmpty ? null : allTemplates.first;
    if (history.isNotEmpty && allTemplates.isNotEmpty) {
      final lastTid = history.first.session.templateId;
      final idx = allTemplates.indexWhere((x) => x.template.id == lastTid);
      if (idx >= 0) nextTemplate = allTemplates[(idx + 1) % allTemplates.length];
    }

    final heroText = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(active != null ? 'TREINO EM ANDAMENTO' : 'PRÓXIMO TREINO', style: t.labelSmall?.copyWith(color: AppColors.ember)),
                const SizedBox(height: 8),
                Padding(
                  // No celular, espaço para o Vulkan no canto de cima.
                  padding: EdgeInsets.only(right: desktop ? 0 : 66),
                  child: Text(
                    active?.session.name ?? nextTemplate?.template.name ?? 'Nenhuma ficha ainda',
                    style: t.headlineMedium,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  active != null
                      ? '${active.doneSets}/${active.totalSets} séries concluídas'
                      : nextTemplate == null
                          ? 'Use uma ficha pronta, monte a sua ou peça uma ao Vulkan.'
                          : nextTemplate.exercises.map((e) => exercises[e.exerciseId]?.name ?? '').where((n) => n.isNotEmpty).take(4).join(' · '),
                  style: t.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 18),
                LavaButton(
                  label: active != null
                      ? 'Continuar treino'
                      : nextTemplate == null
                          ? 'Ver fichas'
                          : 'Iniciar treino',
                  icon: active == null && nextTemplate == null ? Icons.view_list_outlined : Icons.play_arrow_rounded,
                  expand: false,
                  onPressed: () async {
                    if (active == null && nextTemplate == null) {
                      context.go(Routes.workouts);
                      return;
                    }
                    if (active == null) {
                      await ref.read(sessionRepositoryProvider).start(templateId: nextTemplate?.template.id);
                    }
                    if (context.mounted) context.go(Routes.session);
                  },
                ),
              ],
            );

    final hero = ObsidianCard(
      glow: true,
      padding: const EdgeInsets.all(22),
      gradient: const LinearGradient(
        colors: [Color(0xFF3B1408), Color(0xFF1C0F12), Color(0xFF110E16)],
        stops: [0, 0.5, 1],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
      ),
      // Celular: o Vulkan fica no canto de cima e o texto ocupa a largura toda
      // (lado a lado, título e botão eram cortados em telas estreitas).
      child: desktop
          ? Row(
              children: [
                Expanded(child: heroText),
                const SizedBox(width: 8),
                const VulkanAvatar(size: 150, backdrop: false),
              ],
            )
          : Stack(
              clipBehavior: Clip.none,
              children: [
                heroText,
                const Positioned(top: -12, right: -8, child: VulkanAvatar(size: 76, backdrop: false)),
              ],
            ),
    );

    final kpis = ResponsiveGrid(
      spacing: desktop ? 14 : 10,
      columns: Responsive.columns(context, mobile: 2, tablet: 4, desktop: 4),
      children: [
        StatTile(
          label: 'Sequência',
          value: '${stats.weeklyStreak} sem',
          icon: Icons.local_fire_department,
          color: AppColors.lava,
          help: 'Quantas semanas seguidas você treinou pelo menos uma vez. Treine toda semana para o número subir.',
        ),
        StatTile(
          label: 'Semana',
          value: '${stats.workoutsThisWeek} treinos',
          icon: Icons.calendar_today_outlined,
          color: AppColors.sheen,
          help: 'Treinos que você terminou desde segunda-feira.',
        ),
        StatTile(
          label: 'Volume semanal',
          value: stats.weeks.isEmpty ? '—' : Fmt.tonnage(stats.weeks.last.volume, unit),
          icon: Icons.stacked_bar_chart,
          color: AppColors.info,
          help: 'Todo o peso que você levantou na semana: peso × repetições de cada série, somados. '
              'Ex.: 3 séries de 10 com 20 kg = 600 kg. Se esse número sobe com o tempo, você está evoluindo.',
        ),
        StatTile(
          label: 'Recordes',
          value: '${stats.prEvents.length}',
          icon: Icons.emoji_events_outlined,
          color: AppColors.warning,
          help: 'Vezes em que você bateu sua melhor marca num exercício: mais peso ou mais repetições do que nunca.',
        ),
      ],
    );

    final weekCard = ObsidianCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('TREINOS POR SEMANA', style: t.labelSmall)),
              TextButton(onPressed: () => context.go(Routes.progress), child: const Text('Ver progresso')),
            ],
          ),
          LavaBarChart(
            height: desktop ? 160 : 120,
            values: [for (final w in stats.weeks) w.workouts.toDouble()],
            labels: [for (final w in stats.weeks) '${w.weekStart.day}/${w.weekStart.month}'],
            formatter: (v) => '${v.toInt()} treinos',
          ),
        ],
      ),
    );

    final vulkanCard = ObsidianCard(
      onTap: () => context.go(Routes.vulkan),
      tint: AppColors.sheen,
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const VulkanAvatar(size: 78, backdrop: false),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Vulkan', style: t.titleMedium),
                    const Pill('seu treinador', color: AppColors.ember),
                  ],
                ),
                const SizedBox(height: 8),
                // Balão de fala
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF221F2B),
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(14),
                      bottomLeft: Radius.circular(14),
                      bottomRight: Radius.circular(14),
                      topLeft: Radius.circular(4),
                    ),
                    border: Border.all(color: const Color(0xFF34303F)),
                  ),
                  child: Text(
                    _vulkanLine(stats, name),
                    style: t.bodySmall?.copyWith(color: AppColors.textPrimary, height: 1.4),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ],
      ),
    );

    final nutritionCard = ObsidianCard(
      onTap: () => context.go(Routes.nutrition),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('HOJE', style: t.labelSmall),
          const SizedBox(height: 10),
          _MiniBar(label: 'Calorias', value: nutrition?.kcal ?? 0, goal: profile?.kcalGoal ?? 2500, suffix: 'kcal', color: AppColors.lava),
          const SizedBox(height: 10),
          _MiniBar(label: 'Proteína', value: nutrition?.protein ?? 0, goal: profile?.proteinGoal ?? 160, suffix: 'g', color: AppColors.ember),
          const SizedBox(height: 10),
          _MiniBar(label: 'Água', value: nutrition?.waterMl ?? 0, goal: profile?.waterGoalMl ?? 3000, suffix: 'ml', color: AppColors.info),
        ],
      ),
    );

    final nextAchievement = achievements.where((a) => !a.unlocked).firstOrNull;
    final achievementCard = ObsidianCard(
      onTap: () => context.go(Routes.achievements),
      child: Row(
        children: [
          Icon(Icons.military_tech, color: nextAchievement == null ? AppColors.ember : AppColors.textSecondary, size: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nextAchievement == null ? 'Obsidiana Pura alcançada' : 'Próxima conquista: ${nextAchievement.title}', style: t.titleSmall),
                const SizedBox(height: 4),
                Text(nextAchievement?.description ?? 'Você desbloqueou todas as conquistas.', style: t.bodySmall),
                if (nextAchievement != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: nextAchievement.ratio, minHeight: 6, color: AppColors.lava, backgroundColor: AppColors.obsidian3),
                  ),
                ],
              ],
            ),
          ),
          Text('${achievements.where((a) => a.unlocked).length}/${achievements.length}', style: t.titleMedium?.copyWith(color: AppColors.ember)),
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
              Row(
                children: [
                  if (!desktop) ...[const ObsidianLogo(size: 38), const SizedBox(width: 12)],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(Fmt.full(DateTime.now()).toUpperCase(), style: t.labelSmall),
                        const SizedBox(height: 4),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: '${greeting(DateTime.now())}${name.isEmpty ? '' : ', '}'),
                              if (name.isNotEmpty)
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.baseline,
                                  baseline: TextBaseline.alphabetic,
                                  child: ShaderMask(
                                    shaderCallback: (r) => AppColors.lavaGradient.createShader(r),
                                    child: Text(name, style: (desktop ? t.displaySmall : t.headlineMedium)?.copyWith(color: Colors.white)),
                                  ),
                                ),
                            ],
                          ),
                          style: desktop ? t.displaySmall : t.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                  if (user?.isDemo ?? false) const Pill('DEMO', color: AppColors.sheen, icon: Icons.science_outlined),
                ],
              ),
              const TourOffer(),
              const SizedBox(height: 20),
              hero,
              const SizedBox(height: 16),
              kpis,
              const SizedBox(height: 16),
              if (desktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: weekCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 2, child: Column(children: [vulkanCard, const SizedBox(height: 16), nutritionCard])),
                  ],
                )
              else ...[
                vulkanCard,
                const SizedBox(height: 16),
                weekCard,
                const SizedBox(height: 16),
                nutritionCard,
              ],
              const SizedBox(height: 16),
              achievementCard,
            ],
          ),
        ),
      ],
    );
  }

  static String _vulkanLine(ProgressStats s, String name) {
    final who = name.isEmpty ? '' : '$name, ';
    if (s.totalWorkouts == 0) return 'E aí, ${name.isEmpty ? 'atleta' : name}! Bora fazer o primeiro treino hoje? Te ajudo a montar a ficha.';
    if (s.workoutsThisWeek == 0) return '${who}ainda não rolou treino essa semana. Que tal hoje? Nem que seja um rapidinho.';
    if (s.prEvents.isNotEmpty && DateTime.now().difference(s.prEvents.first.date).inDays < 7) {
      return '${who}recorde novo essa semana! Mandou muito bem, continua assim. 💪';
    }
    if (s.weeklyStreak >= 4) return '$who${s.weeklyStreak} semanas seguidas treinando. Essa constância é o que dá resultado!';
    return '${who}tô aqui se precisar de ajuda com carga, técnica ou dieta. Bora pro próximo treino?';
  }
}

class _MiniBar extends StatelessWidget {
  const _MiniBar({required this.label, required this.value, required this.goal, required this.suffix, required this.color});
  final String label;
  final int value;
  final int goal;
  final String suffix;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: t.bodySmall)),
            Text('$value / $goal $suffix', style: t.labelMedium?.copyWith(color: AppColors.textPrimary)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: goal == 0 ? 0 : (value / goal).clamp(0, 1), minHeight: 6, color: color, backgroundColor: AppColors.obsidian3),
        ),
      ],
    );
  }
}

/// Acesso para os testes de widget.
@visibleForTesting
String vulkanHomeLine(ProgressStats s, String name) => HomePage._vulkanLine(s, name);
