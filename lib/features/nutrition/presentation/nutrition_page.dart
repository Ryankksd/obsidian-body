import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../../data/db/app_database.dart';
import '../../settings/data/profile_repository.dart';
import '../data/nutrition_repository.dart';

/// Nutrição básica: meta de calorias/macros e água do dia.
class NutritionPage extends ConsumerWidget {
  const NutritionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(todayNutritionProvider);
    final profile = ref.watch(profileProvider).value;
    final t = Theme.of(context).textTheme;
    final repo = ref.read(nutritionRepositoryProvider);

    return ListView(
      padding: Responsive.pagePadding(context),
      children: [
        PageBody(
          maxWidth: 1000,
          child: day.when(
            loading: () => const LoadingState(),
            error: (e, _) => const ErrorState(),
            data: (d) {
              final p = profile;
              final kcalGoal = p?.kcalGoal ?? 2500;
              final waterGoal = p?.waterGoalMl ?? 3000;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    title: 'Nutrição',
                    subtitle: Fmt.full(DateTime.now()),
                    actions: [
                      IconButton(
                        tooltip: 'Metas',
                        icon: const Icon(Icons.tune),
                        onPressed: p == null ? null : () => showDialog<void>(context: context, builder: (_) => _GoalsDialog(profile: p)),
                      ),
                    ],
                  ),
                  ResponsiveGrid(
                    columns: Responsive.columns(context, mobile: 1, tablet: 2, desktop: 2),
                    children: [
                      ObsidianCard(
                        child: Row(
                          children: [
                            _Ring(value: d.kcal / kcalGoal, size: 120, label: '${d.kcal}', caption: 'de $kcalGoal kcal'),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                children: [
                                  _MacroBar(label: 'Proteína', value: d.protein, goal: p?.proteinGoal ?? 160, color: AppColors.lava),
                                  const SizedBox(height: 12),
                                  _MacroBar(label: 'Carboidrato', value: d.carbs, goal: p?.carbsGoal ?? 280, color: AppColors.ember),
                                  const SizedBox(height: 12),
                                  _MacroBar(label: 'Gordura', value: d.fat, goal: p?.fatGoal ?? 70, color: AppColors.sheen),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      ObsidianCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.water_drop_outlined, color: AppColors.info),
                                const SizedBox(width: 8),
                                Text('ÁGUA', style: t.labelSmall),
                                const Spacer(),
                                Text('${Fmt.number(d.waterMl / 1000, maxDecimals: 2)} / ${Fmt.number(waterGoal / 1000, maxDecimals: 1)} L', style: t.titleMedium),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: (d.waterMl / waterGoal).clamp(0, 1),
                                minHeight: 14,
                                color: AppColors.info,
                                backgroundColor: AppColors.obsidian3,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final ml in [250, 500, 750])
                                  OutlinedButton.icon(
                                    onPressed: () => repo.add(label: 'Água', waterMl: ml),
                                    icon: const Icon(Icons.add, size: 16),
                                    label: Text('$ml ml'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(child: Text('REFEIÇÕES DE HOJE', style: t.labelSmall)),
                      FilledButton.icon(
                        onPressed: () => showDialog<void>(context: context, builder: (_) => const _MealDialog()),
                        icon: const Icon(Icons.add),
                        label: const Text('Adicionar'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (d.logs.where((l) => l.kcal > 0 || l.protein > 0).isEmpty)
                    const EmptyState(
                      icon: Icons.restaurant_outlined,
                      title: 'Nada registrado hoje',
                      message: 'Toque em "Adicionar" depois de comer e anote as calorias e a proteína. '
                          'Para a água, use os botões de 250, 500 ou 750 ml.',
                      compact: true,
                    ),
                  for (final l in d.logs.where((l) => l.kcal > 0 || l.protein > 0))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ObsidianCard(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            Text(Fmt.time(l.date), style: t.labelMedium),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(l.label.isEmpty ? 'Refeição' : l.label, style: t.titleSmall, overflow: TextOverflow.ellipsis),
                                  Text('${l.kcal} kcal · P${l.protein} C${l.carbs} G${l.fat}', style: t.bodySmall),
                                ],
                              ),
                            ),
                            IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => repo.remove(l.id)),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    'Orientação geral. Para dietas específicas ou condições de saúde, procure um nutricionista.',
                    style: t.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.value, required this.size, required this.label, required this.caption});
  final double value;
  final double size;
  final String label;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(value),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: t.headlineSmall),
              Text(caption, style: t.labelSmall, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * 0.09;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.obsidian3);
    final sweep = math.pi * 2 * value.clamp(0, 1);
    canvas.drawArc(
      r,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(colors: [AppColors.magma, AppColors.lava, AppColors.ember], transform: GradientRotation(-math.pi / 2))
            .createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value;
}

class _MacroBar extends StatelessWidget {
  const _MacroBar({required this.label, required this.value, required this.goal, required this.color});
  final String label;
  final int value;
  final int goal;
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
            Text('$value / $goal g', style: t.labelMedium?.copyWith(color: AppColors.textPrimary)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(value: goal == 0 ? 0 : (value / goal).clamp(0, 1), minHeight: 7, color: color, backgroundColor: AppColors.obsidian3),
        ),
      ],
    );
  }
}

class _MealDialog extends ConsumerStatefulWidget {
  const _MealDialog();

  @override
  ConsumerState<_MealDialog> createState() => _MealDialogState();
}

class _MealDialogState extends ConsumerState<_MealDialog> {
  final _label = TextEditingController();
  final _kcal = TextEditingController();
  final _p = TextEditingController();
  final _c = TextEditingController();
  final _f = TextEditingController();

  @override
  void dispose() {
    for (final c in [_label, _kcal, _p, _c, _f]) {
      c.dispose();
    }
    super.dispose();
  }

  int _n(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    Widget num(TextEditingController c, String label, String suffix) => Expanded(
          child: TextField(controller: c, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: label, suffixText: suffix)),
        );
    return AlertDialog(
      title: const Text('Adicionar refeição'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _label, decoration: const InputDecoration(labelText: 'Descrição (ex.: Almoço)')),
            const SizedBox(height: 12),
            Row(children: [num(_kcal, 'Calorias', 'kcal')]),
            const SizedBox(height: 12),
            Row(children: [num(_p, 'Proteína', 'g'), const SizedBox(width: 8), num(_c, 'Carbo', 'g'), const SizedBox(width: 8), num(_f, 'Gordura', 'g')]),
            const SizedBox(height: 8),
            Text('Dica: se não souber as calorias, deixe em branco que calculamos pelos macros.', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () async {
            var kcal = _n(_kcal);
            if (kcal == 0) kcal = _n(_p) * 4 + _n(_c) * 4 + _n(_f) * 9;
            await ref.read(nutritionRepositoryProvider).add(label: _label.text.trim(), kcal: kcal, protein: _n(_p), carbs: _n(_c), fat: _n(_f));
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}

class _GoalsDialog extends ConsumerStatefulWidget {
  const _GoalsDialog({required this.profile});
  final Profile profile;

  @override
  ConsumerState<_GoalsDialog> createState() => _GoalsDialogState();
}

class _GoalsDialogState extends ConsumerState<_GoalsDialog> {
  late final _kcal = TextEditingController(text: '${widget.profile.kcalGoal}');
  late final _p = TextEditingController(text: '${widget.profile.proteinGoal}');
  late final _c = TextEditingController(text: '${widget.profile.carbsGoal}');
  late final _f = TextEditingController(text: '${widget.profile.fatGoal}');
  late final _w = TextEditingController(text: '${widget.profile.waterGoalMl}');

  @override
  void dispose() {
    for (final c in [_kcal, _p, _c, _f, _w]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget field(TextEditingController c, String label, String suffix) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(controller: c, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: label, suffixText: suffix)),
        );
    int n(TextEditingController c, int fallback) => int.tryParse(c.text.trim()) ?? fallback;
    return AlertDialog(
      title: const Text('Metas diárias'),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              field(_kcal, 'Calorias', 'kcal'),
              field(_p, 'Proteína', 'g'),
              field(_c, 'Carboidrato', 'g'),
              field(_f, 'Gordura', 'g'),
              field(_w, 'Água', 'ml'),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () async {
            final p = widget.profile;
            await ref.read(profileRepositoryProvider).update(ProfilesCompanion(
                  kcalGoal: Value(n(_kcal, p.kcalGoal)),
                  proteinGoal: Value(n(_p, p.proteinGoal)),
                  carbsGoal: Value(n(_c, p.carbsGoal)),
                  fatGoal: Value(n(_f, p.fatGoal)),
                  waterGoalMl: Value(n(_w, p.waterGoalMl)),
                ));
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
