import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../vulkan/presentation/vulkan_avatar.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../exercises/data/exercise_repository.dart';
import '../../progress/presentation/progress_providers.dart';
import '../../settings/data/profile_repository.dart';
import '../data/session_repository.dart';
import '../domain/training_math.dart';

/// Histórico completo com calendário e sequência.
class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(sessionHistoryProvider);
    final stats = ref.watch(progressStatsProvider).value;
    final desktop = Responsive.isDesktop(context);

    return history.when(
      loading: () => const LoadingState(),
      error: (e, _) => ErrorState(onRetry: () => ref.invalidate(sessionHistoryProvider)),
      data: (sessions) {
        final days = {for (final s in sessions) TrainingMath.dateOnly(s.session.startedAt.toLocal())};
        final filtered = _selectedDay == null
            ? sessions
            : sessions.where((s) => TrainingMath.dateOnly(s.session.startedAt.toLocal()) == _selectedDay).toList();

        final calendar = ObsidianCard(
          child: _MonthCalendar(
            month: _month,
            workoutDays: days,
            selected: _selectedDay,
            onMonthChanged: (m) => setState(() => _month = m),
            onDayTap: (d) => setState(() => _selectedDay = _selectedDay == d ? null : d),
          ),
        );

        final streaks = Row(
          children: [
            Expanded(
              child: StatTile(
                label: 'Sequência semanal',
                value: '${stats?.weeklyStreak ?? 0}',
                caption: 'semanas seguidas',
                icon: Icons.local_fire_department,
                accent: (stats?.weeklyStreak ?? 0) > 0,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatTile(label: 'Dias seguidos', value: '${stats?.dailyStreak ?? 0}', caption: 'sequência diária', icon: Icons.bolt, color: AppColors.warning),
            ),
          ],
        );

        final list = filtered.isEmpty
            ? EmptyState(
                icon: Icons.event_busy_outlined,
                art: _selectedDay == null ? const VulkanAvatar(size: 96) : null,
                title: _selectedDay == null ? 'Nenhum treino ainda' : 'Sem treino neste dia',
                message: _selectedDay == null
                    ? 'Cada treino que você terminar fica salvo aqui, com os pesos e repetições. '
                        'Os dias treinados ficam marcados no calendário.'
                    : 'Escolha outro dia no calendário.',
                actionLabel: _selectedDay == null ? 'Escolher um treino' : null,
                onAction: _selectedDay == null ? () => context.go(Routes.workouts) : null,
                compact: true,
              )
            : Column(
                children: [
                  for (final s in filtered) ...[
                    _SessionTile(view: s),
                    const SizedBox(height: 10),
                  ],
                ],
              );

        return ListView(
          padding: Responsive.pagePadding(context),
          children: [
            PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(title: 'Histórico', subtitle: '${sessions.length} treinos forjados'),
                  if (desktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 400, child: Column(children: [calendar, const SizedBox(height: 14), streaks])),
                        const SizedBox(width: 20),
                        Expanded(child: list),
                      ],
                    )
                  else ...[
                    calendar,
                    const SizedBox(height: 14),
                    streaks,
                    const SizedBox(height: 20),
                    list,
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

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.month,
    required this.workoutDays,
    required this.selected,
    required this.onMonthChanged,
    required this.onDayTap,
  });

  final DateTime month;
  final Set<DateTime> workoutDays;
  final DateTime? selected;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDayTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final first = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = first.weekday - 1; // segunda = 0
    final today = TrainingMath.dateOnly(DateTime.now());
    final count = workoutDays.where((d) => d.year == month.year && d.month == month.month).length;
    const weekdays = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];

    return Column(
      children: [
        Row(
          children: [
            IconButton(onPressed: () => onMonthChanged(DateTime(month.year, month.month - 1)), icon: const Icon(Icons.chevron_left)),
            Expanded(
              child: Column(
                children: [
                  Text(Fmt.monthYear(first), style: t.titleMedium),
                  Text('$count treinos', style: t.bodySmall),
                ],
              ),
            ),
            IconButton(onPressed: () => onMonthChanged(DateTime(month.year, month.month + 1)), icon: const Icon(Icons.chevron_right)),
          ],
        ),
        const SizedBox(height: 10),
        Row(children: [for (final w in weekdays) Expanded(child: Center(child: Text(w, style: t.labelSmall)))]),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
          children: [
            for (var i = 0; i < leading; i++) const SizedBox(),
            for (var d = 1; d <= daysInMonth; d++)
              Builder(builder: (context) {
                final date = DateTime(month.year, month.month, d);
                final trained = workoutDays.contains(date);
                final isToday = date == today;
                final isSelected = date == selected;
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: trained ? () => onDayTap(date) : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: trained ? AppColors.lavaGradient : null,
                      color: trained ? null : AppColors.obsidian2.withValues(alpha: 0.6),
                      border: isSelected
                          ? Border.all(color: Colors.white, width: 2)
                          : (isToday ? Border.all(color: AppColors.ember, width: 1.2) : null),
                      boxShadow: trained ? [BoxShadow(color: AppColors.lava.withValues(alpha: 0.3), blurRadius: 8)] : null,
                    ),
                    child: Center(
                      child: Text(
                        '$d',
                        style: t.labelLarge?.copyWith(
                          color: trained ? const Color(0xFF1A0A02) : AppColors.textSecondary,
                          fontWeight: trained ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ],
    );
  }
}

class _SessionTile extends ConsumerWidget {
  const _SessionTile({required this.view});
  final SessionView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(unitProvider);
    final exercises = ref.watch(exerciseMapProvider).value ?? const {};
    final t = Theme.of(context).textTheme;
    final start = view.session.startedAt.toLocal();
    return ObsidianCard(
      onTap: () => context.go(Routes.sessionDetail(view.session.id)),
      child: Row(
        children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: AppColors.obsidian2, borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                Text('${start.day}', style: t.headlineSmall?.copyWith(color: AppColors.ember)),
                Text(Fmt.weekdayShort(start).toUpperCase(), style: t.labelSmall),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(view.session.name, style: t.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(
                  view.blocks.map((b) => exercises[b.exerciseId]?.name ?? '').where((e) => e.isNotEmpty).join(' · '),
                  style: t.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    Pill(Fmt.durationHuman(view.duration), icon: Icons.timer_outlined),
                    Pill('${view.doneSets} séries'),
                    Pill(Fmt.tonnage(view.volume, unit), color: AppColors.ember),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    );
  }
}
