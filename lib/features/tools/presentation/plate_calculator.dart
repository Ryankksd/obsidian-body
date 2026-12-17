import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../settings/data/app_settings.dart';
import '../../settings/data/profile_repository.dart';
import '../../workouts/domain/training_math.dart';
import '../../workouts/domain/training_models.dart';

void showPlateCalculatorSheet(BuildContext context, {double? initialKg}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: PlateCalculator(initialKg: initialKg),
      ),
    ),
  );
}

/// Calculadora de anilhas com visualização da barra carregada.
class PlateCalculator extends ConsumerStatefulWidget {
  const PlateCalculator({super.key, this.initialKg});
  final double? initialKg;

  @override
  ConsumerState<PlateCalculator> createState() => _PlateCalculatorState();
}

class _PlateCalculatorState extends ConsumerState<PlateCalculator> {
  late final _target = TextEditingController(text: widget.initialKg == null ? '100' : Fmt.number(widget.initialKg!));
  late double _bar = ref.read(appSettingsProvider).barWeight;

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  static const _kgPlates = [25.0, 20.0, 15.0, 10.0, 5.0, 2.5, 1.25];
  static const _lbPlates = [45.0, 35.0, 25.0, 10.0, 5.0, 2.5];

  static Color plateColor(double p, WeightUnit unit) {
    final kg = unit == WeightUnit.kg ? p : TrainingMath.lbToKg(p);
    if (kg >= 24) return const Color(0xFFD7263D);
    if (kg >= 19) return const Color(0xFF2E5EAA);
    if (kg >= 14) return const Color(0xFFF5B700);
    if (kg >= 9) return const Color(0xFF3E9E5B);
    if (kg >= 4.5) return const Color(0xFFE8E6E1);
    return AppColors.obsidian4;
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(unitProvider);
    final t = Theme.of(context).textTheme;
    final bars = unit == WeightUnit.kg ? const [20.0, 15.0, 10.0, 0.0] : const [45.0, 35.0, 25.0, 0.0];
    if (!bars.contains(_bar)) _bar = bars.first;
    final target = Fmt.parseDecimal(_target.text) ?? 0;
    final result = TrainingMath.plates(
      target: target,
      barWeight: _bar,
      available: unit == WeightUnit.kg ? _kgPlates : _lbPlates,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(child: Text('Calculadora de anilhas', style: t.headlineSmall)),
            const HelpButton(
              title: 'Calculadora de anilhas',
              text: 'Diga o peso total que quer na barra e o peso da barra. '
                  'O app mostra quais anilhas colocar em CADA lado.',
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _target,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'Carga total (${unit.key})'),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<double>(
                isExpanded: true,
                initialValue: _bar,
                decoration: const InputDecoration(labelText: 'Barra'),
                items: [
                  for (final b in bars)
                    DropdownMenuItem(value: b, child: Text(b == 0 ? 'Sem barra' : '${Fmt.number(b)} ${unit.key}', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setState(() => _bar = v ?? _bar),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        SizedBox(height: 120, child: CustomPaint(painter: _BarbellPainter(result.perSide, unit))),
        const SizedBox(height: 16),
        Text(
          result.perSide.isEmpty ? 'Só a barra.' : 'Por lado: ${result.perSide.map(Fmt.number).join(' + ')} ${unit.key}',
          style: t.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          result.exact
              ? 'Total exato: ${Fmt.number(result.achieved)} ${unit.key}'
              : 'Mais próximo: ${Fmt.number(result.achieved)} ${unit.key} (faltam ${Fmt.number(result.remainder)} ${unit.key})',
          style: t.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _BarbellPainter extends CustomPainter {
  _BarbellPainter(this.plates, this.unit);
  final List<double> plates;
  final WeightUnit unit;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final barPaint = Paint()..color = const Color(0xFFB8B6C0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, cy - 4, size.width, 8), const Radius.circular(4)),
      barPaint,
    );
    final maxP = unit == WeightUnit.kg ? 25.0 : 45.0;
    void side(bool left) {
      var x = left ? size.width * 0.32 : size.width * 0.68;
      canvas.drawRect(Rect.fromCenter(center: Offset(x, cy), width: 8, height: 30), barPaint);
      x += left ? -8 : 8;
      for (final p in plates) {
        final h = 40 + 70 * (p / maxP).clamp(0.0, 1.0);
        final w = p >= 5 ? 14.0 : 9.0;
        final rect = Rect.fromLTWH(left ? x - w : x, cy - h / 2, w, h);
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)), Paint()..color = _PlateCalculatorState.plateColor(p, unit));
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(3)),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = Colors.black.withValues(alpha: 0.4),
        );
        x += left ? -(w + 2) : (w + 2);
      }
    }

    side(true);
    side(false);
  }

  @override
  bool shouldRepaint(_BarbellPainter old) => old.plates != plates;
}
