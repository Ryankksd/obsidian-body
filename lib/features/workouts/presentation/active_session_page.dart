import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/ember_burst.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../../data/db/app_database.dart';
import '../../exercises/data/exercise_repository.dart';
import '../../exercises/presentation/exercise_picker.dart';
import '../../settings/data/profile_repository.dart';
import '../../tools/presentation/plate_calculator.dart';
import '../data/session_repository.dart';
import '../domain/training_math.dart';
import '../domain/training_models.dart';
import 'routine_editor_page.dart';
import 'session_providers.dart';
import 'workouts_page.dart';

final _lastPerformanceProvider = FutureProvider.autoDispose.family<List<SessionSet>, (String, String)>(
  (ref, key) => ref.watch(sessionRepositoryProvider).lastPerformance(key.$1, excludeSessionId: key.$2),
);

/// Modo "Treino em andamento".
class ActiveSessionPage extends ConsumerWidget {
  const ActiveSessionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeSessionProvider);
    return Scaffold(
      body: SafeArea(
        child: active.when(
          loading: () => const LoadingState(label: 'Acendendo a forja…'),
          error: (e, _) => ErrorState(onRetry: () => ref.invalidate(activeSessionProvider)),
          data: (view) {
            if (view == null) {
              return EmptyState(
                icon: Icons.fitness_center,
                title: 'Nenhum treino em andamento',
                message: 'Escolha uma ficha ou comece um treino livre.',
                actionLabel: 'Ir para treinos',
                onAction: () => context.go(Routes.workouts),
              );
            }
            return _SessionBody(view: view);
          },
        ),
      ),
    );
  }
}

class _SessionBody extends ConsumerStatefulWidget {
  const _SessionBody({required this.view});
  final SessionView view;

  @override
  ConsumerState<_SessionBody> createState() => _SessionBodyState();
}

class _SessionBodyState extends ConsumerState<_SessionBody> {
  late final _notes = TextEditingController(text: widget.view.session.notes);

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final view = widget.view;
    final repo = ref.read(sessionRepositoryProvider);
    if (view.doneSets == 0) {
      final discard = await confirmDialog(
        context,
        title: 'Nenhuma série concluída',
        message: 'Quer descartar este treino?',
        confirmLabel: 'Descartar',
        destructive: true,
      );
      if (discard) {
        await repo.discard(view.session.id);
        ref.read(restTimerProvider.notifier).skip();
        if (mounted) context.go(Routes.home);
      }
      return;
    }
    final ok = await confirmDialog(
      context,
      title: 'Finalizar treino?',
      message: '${view.doneSets} de ${view.totalSets} séries concluídas. Séries não marcadas serão descartadas.',
      confirmLabel: 'Finalizar',
    );
    if (!ok) return;
    await repo.updateNotes(view.session.id, _notes.text);
    final unit = ref.read(unitProvider);
    final duration = view.duration;
    final volume = view.volume;
    final sets = view.doneSets;
    await repo.finish(view.session.id);
    ref.read(restTimerProvider.notifier).skip();
    Haptics.medium();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.local_fire_department, color: AppColors.lava, size: 40),
        title: const Text('Treino forjado'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(view.session.name, style: Theme.of(ctx).textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _SummaryStat('Duração', Fmt.durationHuman(duration)),
                _SummaryStat('Séries', '$sets'),
                _SummaryStat('Volume', Fmt.tonnage(volume, unit)),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '"Pedra bruta não vira obsidiana sem calor." — Vulkan',
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(fontStyle: FontStyle.italic),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))],
      ),
    );
    if (mounted) context.go(Routes.home);
  }

  Future<void> _discard() async {
    final ok = await confirmDialog(
      context,
      title: 'Descartar treino?',
      message: 'Todas as séries desta sessão serão apagadas.',
      confirmLabel: 'Descartar',
      destructive: true,
    );
    if (!ok) return;
    await ref.read(sessionRepositoryProvider).discard(widget.view.session.id);
    ref.read(restTimerProvider.notifier).skip();
    if (mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final t = Theme.of(context).textTheme;
    final now = ref.watch(tickerProvider).value ?? DateTime.now();
    final elapsed = now.toUtc().difference(view.session.startedAt);
    final unit = ref.watch(unitProvider);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter, control: true): _finish,
        const SingleActivator(LogicalKeyboardKey.escape): () => context.go(Routes.home),
      },
      child: Focus(
        autofocus: true,
        child: Column(
          children: [
            // Cabeçalho
            Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 12),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF1F1E26)))),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Minimizar (o treino continua)',
                    onPressed: () => context.go(Routes.home),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: () async {
                            final name = await promptText(context, title: 'Nome do treino', label: 'Nome', initial: view.session.name);
                            if (name != null && name.trim().isNotEmpty) {
                              await ref.read(sessionRepositoryProvider).rename(view.session.id, name.trim());
                            }
                          },
                          child: Text(view.session.name, style: t.titleLarge, overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.timer_outlined, size: 14, color: AppColors.ember),
                            const SizedBox(width: 4),
                            Text(Fmt.duration(elapsed), style: t.labelMedium?.copyWith(color: AppColors.ember, fontFeatures: const [FontFeature.tabularFigures()])),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Text(
                                '${view.doneSets}/${view.totalSets} séries · ${Fmt.tonnage(view.volume, unit)}',
                                style: t.labelMedium,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'discard') _discard();
                      if (v == 'plates') showPlateCalculatorSheet(context);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'plates', child: Text('Calculadora de anilhas')),
                      PopupMenuItem(value: 'discard', child: Text('Descartar treino')),
                    ],
                  ),
                  const SizedBox(width: 4),
                  LavaButton(label: 'Finalizar', expand: false, compact: true, onPressed: _finish),
                ],
              ),
            ),
            const _RestTimerBar(),
            Expanded(
              child: ListView(
                padding: Responsive.pagePadding(context).copyWith(top: 16),
                children: [
                  PageBody(
                    maxWidth: 860,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (view.blocks.isEmpty)
                          const EmptyState(
                            icon: Icons.add_circle_outline,
                            title: 'Treino vazio',
                            message: 'Adicione o primeiro exercício para começar a registrar.',
                            compact: true,
                          ),
                        if (view.blocks.isNotEmpty && view.doneSets == 0) const _SessionTip(),
                        for (final block in view.blocks) ...[
                          _ExerciseBlockCard(sessionId: view.session.id, block: block),
                          const SizedBox(height: 14),
                        ],
                        OutlinedButton.icon(
                          onPressed: () async {
                            final id = await pickExercise(context);
                            if (id != null) await ref.read(sessionRepositoryProvider).addExercise(view.session.id, id);
                          },
                          icon: const Icon(Icons.add),
                          label: const Text('Adicionar exercício'),
                        ),
                        const SizedBox(height: 20),
                        TextField(
                          controller: _notes,
                          maxLines: 3,
                          onChanged: (v) => ref.read(sessionRepositoryProvider).updateNotes(view.session.id, v),
                          decoration: const InputDecoration(
                            labelText: 'Notas do treino',
                            hintText: 'Como foi? Energia, sono, dores, ajustes…',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.ember)),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
}

class _RestTimerBar extends ConsumerWidget {
  const _RestTimerBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(restTimerProvider);
    final now = ref.watch(tickerProvider).value ?? DateTime.now();
    final remaining = timer.remaining(now);
    final visible = timer.endsAt != null && remaining > Duration.zero;
    final progress = timer.total.inMilliseconds == 0 ? 0.0 : remaining.inMilliseconds / timer.total.inMilliseconds;
    final t = Theme.of(context).textTheme;
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      child: !visible
          ? const SizedBox(width: double.infinity)
          : Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [AppColors.magma.withValues(alpha: 0.25), AppColors.obsidian1]),
                border: const Border(bottom: BorderSide(color: Color(0x55FF5F1F))),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.hourglass_bottom_rounded, color: AppColors.ember, size: 20),
                      const SizedBox(width: 8),
                      Text('Descanso', style: t.labelMedium),
                      const SizedBox(width: 10),
                      Text(
                        Fmt.duration(remaining),
                        style: t.headlineSmall?.copyWith(color: AppColors.ember, fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                      const Spacer(),
                      TextButton(onPressed: () => ref.read(restTimerProvider.notifier).add(const Duration(seconds: -15)), child: const Text('−15')),
                      TextButton(onPressed: () => ref.read(restTimerProvider.notifier).add(const Duration(seconds: 15)), child: const Text('+15')),
                      TextButton(onPressed: () => ref.read(restTimerProvider.notifier).skip(), child: const Text('Pular')),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0, 1),
                      minHeight: 4,
                      color: AppColors.lava,
                      backgroundColor: AppColors.obsidian3,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _ExerciseBlockCard extends ConsumerWidget {
  const _ExerciseBlockCard({required this.sessionId, required this.block});
  final String sessionId;
  final ExerciseBlock block;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercise = ref.watch(exerciseByIdProvider(block.exerciseId)).value;
    final last = ref.watch(_lastPerformanceProvider((block.exerciseId, sessionId))).value ?? const [];
    final unit = ref.watch(unitProvider);
    final repo = ref.read(sessionRepositoryProvider);
    final t = Theme.of(context).textTheme;

    final suggestion = last.isEmpty
        ? null
        : TrainingMath.suggestProgression(
            lastSets: last.map(SessionView.toLogged).toList(),
            lastRpe: last.map((s) => s.rpe).whereType<double>().maxOrNull,
            increment: unit == WeightUnit.kg ? 2.5 : TrainingMath.lbToKg(5),
          );

    return ObsidianCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      glow: block.sets.isNotEmpty && block.doneCount == block.sets.length,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              MuscleDot(muscle: exercise?.muscle ?? 'cardio', size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exercise?.name ?? '…', style: t.titleMedium),
                    if (last.isNotEmpty)
                      Text(
                        'Última vez: ${last.map((s) => '${Fmt.weight(s.weight, unit, withUnit: false)}×${s.reps}').join(' · ')} ${unit.key}',
                        style: t.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'remove') await repo.removeExercise(sessionId, block);
                  if (v == 'details' && context.mounted) context.push(Routes.exercise(block.exerciseId));
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'details', child: Text('Ver execução e histórico')),
                  PopupMenuItem(value: 'remove', child: Text('Remover exercício')),
                ],
              ),
            ],
          ),
          if (suggestion != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: AppColors.lava.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.lava.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.trending_up, size: 16, color: AppColors.ember),
                  const SizedBox(width: 8),
                  Expanded(child: Text(suggestion.message.replaceAll(' kg', ' ${unit.key}'), style: t.bodySmall?.copyWith(color: AppColors.textPrimary))),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(width: 44, child: Text('SÉRIE', style: t.labelSmall)),
              Expanded(flex: 3, child: Text('ANTERIOR', style: t.labelSmall)),
              Expanded(flex: 3, child: Text(unit.key.toUpperCase(), style: t.labelSmall, textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('REPS', style: t.labelSmall, textAlign: TextAlign.center)),
              Expanded(flex: 2, child: Text('RPE', style: t.labelSmall, textAlign: TextAlign.center)),
              const SizedBox(width: 48),
            ],
          ),
          for (var i = 0; i < block.sets.length; i++)
            _SetRow(
              set: block.sets[i],
              index: block.sets.where((s) => SetType.fromKey(s.setType) != SetType.warmup).toList().indexOf(block.sets[i]),
              previous: i < last.length ? last[i] : null,
              exerciseName: exercise?.name,
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => repo.addSet(sessionId, block),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Adicionar série'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetRow extends ConsumerWidget {
  const _SetRow({required this.set, required this.index, required this.previous, this.exerciseName});
  final SessionSet set;
  final int index;
  final SessionSet? previous;
  final String? exerciseName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(unitProvider);
    final repo = ref.read(sessionRepositoryProvider);
    final type = SetType.fromKey(set.setType);
    final t = Theme.of(context).textTheme;

    Future<void> toggle() async {
      final profile = ref.read(profileProvider).value;
      final result = await repo.toggleDone(set, defaultRest: profile?.restSeconds ?? 90);
      if (!set.done) {
        Haptics.light();
        if (result.restSeconds > 0) {
          ref.read(restTimerProvider.notifier).start(Duration(seconds: result.restSeconds), label: exerciseName);
        }
        if (result.prs.isNotEmpty && context.mounted) {
          PrCelebration.show(
            context,
            title: exerciseName ?? 'Recorde pessoal',
            subtitle: '${Fmt.weight(set.weight, unit)} × ${set.reps} · ${result.prs.map((p) => p.label).join(' · ')}',
          );
        }
      }
    }

    return Dismissible(
      key: ValueKey(set.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: AppColors.danger.withValues(alpha: 0.2),
        child: const Icon(Icons.delete_outline, color: AppColors.danger),
      ),
      onDismissed: (_) => repo.removeSet(set.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.only(top: 6, right: 8),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: set.done ? AppColors.lava.withValues(alpha: 0.09) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: PopupMenuButton<SetType>(
                tooltip: 'Tipo de série',
                initialValue: type,
                onSelected: (v) => repo.updateSet(set.id, type: v),
                itemBuilder: (_) => [for (final st in SetType.values) PopupMenuItem(value: st, child: Text(st.label))],
                child: Center(
                  child: Text(
                    type == SetType.normal ? '${index + 1}' : type.badge,
                    style: t.titleSmall?.copyWith(color: SetTypeSelector.colorFor(type), fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                previous == null ? '—' : '${Fmt.weight(previous!.weight, unit, withUnit: false)} × ${previous!.reps}',
                style: t.bodySmall,
              ),
            ),
            Expanded(
              flex: 3,
              child: CompactNumberField(
                key: ValueKey('w${set.id}'),
                initial: set.weight == 0 ? '' : Fmt.weight(set.weight, unit, withUnit: false),
                hint: '0',
                decimal: true,
                onChanged: (v) => repo.updateSet(set.id, weight: Fmt.toKg(Fmt.parseDecimal(v) ?? 0, unit)),
              ),
            ),
            Expanded(
              flex: 2,
              child: CompactNumberField(
                key: ValueKey('r${set.id}'),
                initial: '${set.reps}',
                onChanged: (v) => repo.updateSet(set.id, reps: int.tryParse(v) ?? 0),
              ),
            ),
            Expanded(
              flex: 2,
              child: CompactNumberField(
                key: ValueKey('p${set.id}'),
                initial: set.rpe == null ? '' : Fmt.number(set.rpe!),
                hint: '–',
                decimal: true,
                onChanged: (v) {
                  final n = Fmt.parseDecimal(v);
                  n == null ? repo.updateSet(set.id, clearRpe: true) : repo.updateSet(set.id, rpe: n.clamp(1, 10).toDouble());
                },
              ),
            ),
            SizedBox(
              width: 48,
              child: IconButton(
                tooltip: set.done ? 'Desmarcar' : 'Concluir série',
                onPressed: toggle,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                  child: set.done
                      ? Container(
                          key: const ValueKey('done'),
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            gradient: AppColors.lavaGradient,
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: [BoxShadow(color: AppColors.lava.withValues(alpha: 0.5), blurRadius: 10)],
                          ),
                          child: const Icon(Icons.check_rounded, size: 20, color: Color(0xFF1A0A02)),
                        )
                      : Container(
                          key: const ValueKey('todo'),
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: AppColors.obsidian4, width: 1.5),
                          ),
                          child: const Icon(Icons.check_rounded, size: 18, color: AppColors.textMuted),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// Dica rápida para quem nunca registrou um treino.
class _SessionTip extends ConsumerStatefulWidget {
  const _SessionTip();

  @override
  ConsumerState<_SessionTip> createState() => _SessionTipState();
}

class _SessionTipState extends ConsumerState<_SessionTip> {
  static const _key = 'session_tip_hidden';
  late bool _hidden = ref.read(sharedPreferencesProvider).getBool(_key) ?? false;

  @override
  Widget build(BuildContext context) {
    if (_hidden) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: ObsidianCard(
        tint: AppColors.info,
        padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.lightbulb_outline, color: AppColors.info, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Como funciona', style: t.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    '1. Faça a série no aparelho.\n'
                    '2. Coloque o peso (kg) e quantas repetições conseguiu.\n'
                    '3. Toque no ✓. O descanso começa sozinho.\n'
                    'No fim, toque em Finalizar.',
                    style: t.bodySmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Entendi',
              icon: const Icon(Icons.close, size: 18),
              onPressed: () {
                setState(() => _hidden = true);
                ref.read(sharedPreferencesProvider).setBool(_key, true);
              },
            ),
          ],
        ),
      ),
    );
  }
}
