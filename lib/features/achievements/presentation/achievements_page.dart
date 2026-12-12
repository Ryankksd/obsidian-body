import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../progress/presentation/progress_providers.dart';
import '../../settings/data/profile_repository.dart';
import '../../workouts/data/session_repository.dart';
import '../../workouts/domain/training_math.dart';
import '../domain/achievements.dart';

class AchievementsPage extends ConsumerWidget {
  const AchievementsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(achievementsProvider);
    final history = ref.watch(sessionHistoryProvider).value ?? const [];
    final stats = ref.watch(progressStatsProvider).value;
    final unit = ref.watch(unitProvider);
    final t = Theme.of(context).textTheme;
    final now = DateTime.now();
    final weekStart = TrainingMath.startOfWeek(now);
    final monthStart = DateTime(now.year, now.month);

    ({int workouts, double volume, Duration time, int prs}) summary(DateTime from) {
      final sessions = history.where((s) => !s.session.startedAt.toLocal().isBefore(from)).toList();
      final prs = stats?.prEvents.where((p) => !p.date.isBefore(from)).length ?? 0;
      return (
        workouts: sessions.length,
        volume: sessions.fold(0.0, (a, s) => a + s.volume),
        time: sessions.fold(Duration.zero, (a, s) => a + s.duration),
        prs: prs,
      );
    }

    final week = summary(weekStart);
    final month = summary(monthStart);

    Widget summaryCard(String title, ({int workouts, double volume, Duration time, int prs}) s) => ObsidianCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.labelSmall),
              const SizedBox(height: 14),
              Wrap(
                spacing: 24,
                runSpacing: 12,
                children: [
                  _Metric('Treinos', '${s.workouts}'),
                  _Metric('Volume', Fmt.tonnage(s.volume, unit)),
                  _Metric('Tempo', Fmt.durationHuman(s.time)),
                  _Metric('Recordes', '${s.prs}', accent: s.prs > 0),
                ],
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
              PageHeader(title: 'Conquistas', subtitle: '${list.where((a) => a.unlocked).length} de ${list.length} desbloqueadas'),
              ResponsiveGrid(
                columns: Responsive.columns(context, mobile: 1, tablet: 2, desktop: 2),
                children: [
                  summaryCard('RESUMO DA SEMANA', week),
                  summaryCard('RESUMO DE ${Fmt.monthYear(now).toUpperCase()}', month),
                ],
              ),
              const SizedBox(height: 24),
              ResponsiveGrid(
                columns: Responsive.columns(context, mobile: 1, tablet: 2, desktop: 3),
                children: [for (final a in list) _AchievementCard(a)],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, {this.accent = false});
  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: t.headlineSmall?.copyWith(color: accent ? AppColors.ember : null)),
        Text(label, style: t.bodySmall),
      ],
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard(this.a);
  final Achievement a;

  static const _tierColors = [Color(0xFF8A8796), AppColors.sheen, Color(0xFFB9A8FF), AppColors.lava];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final color = _tierColors[a.tier.clamp(0, 3)];
    return ObsidianCard(
      glow: a.unlocked && a.tier >= 2,
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: a.unlocked
                  ? (a.tier == 3 ? AppColors.lavaGradient : RadialGradient(colors: [color, color.withValues(alpha: 0.4)]))
                  : null,
              color: a.unlocked ? null : AppColors.obsidian2,
              border: Border.all(color: a.unlocked ? color : AppColors.obsidian4, width: 1.5),
              boxShadow: a.unlocked ? [BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 14)] : null,
            ),
            child: Icon(
              a.unlocked ? Icons.diamond : Icons.lock_outline,
              color: a.unlocked ? const Color(0xFF14121A) : AppColors.textMuted,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(a.title, style: t.titleMedium)),
                    const SizedBox(width: 8),
                    Pill(Achievements.tierName(a.tier), color: color),
                  ],
                ),
                const SizedBox(height: 4),
                Text(a.description, style: t.bodySmall),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: a.ratio, minHeight: 5, color: color, backgroundColor: AppColors.obsidian3),
                ),
                const SizedBox(height: 4),
                Text('${Fmt.number(a.progress.clamp(0, a.target), maxDecimals: 1)} / ${Fmt.number(a.target)}', style: t.labelSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
