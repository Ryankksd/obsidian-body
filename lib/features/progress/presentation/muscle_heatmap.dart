import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/labels.dart';

/// Mapa de calor muscular (frente e costas). [heat] vai de 0 a 1 por músculo.
class MuscleHeatmap extends StatelessWidget {
  const MuscleHeatmap({super.key, required this.heat, this.height = 300});

  final Map<String, double> heat;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        SizedBox(
          height: height,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Expanded(child: CustomPaint(size: Size.infinite, painter: _BodyPainter(heat: heat, back: false))),
                    const SizedBox(height: 6),
                    Text('FRENTE', style: t.labelSmall),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Expanded(child: CustomPaint(size: Size.infinite, painter: _BodyPainter(heat: heat, back: true))),
                    const SizedBox(height: 6),
                    Text('COSTAS', style: t.labelSmall),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Frio', style: t.labelSmall),
            const SizedBox(width: 8),
            Container(
              width: 140,
              height: 8,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                gradient: LinearGradient(colors: [for (var i = 0; i <= 10; i++) AppColors.heat(i / 10)]),
              ),
            ),
            const SizedBox(width: 8),
            Text('Lava', style: t.labelSmall?.copyWith(color: AppColors.ember)),
          ],
        ),
      ],
    );
  }

  /// Lista textual acessível (leitores de tela / tooltip).
  static String describe(Map<String, double> heat) {
    final sorted = heat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return sorted.map((e) => '${Labels.muscle(e.key)} ${(e.value * 100).round()}%').join(', ');
  }
}

class _BodyPainter extends CustomPainter {
  _BodyPainter({required this.heat, required this.back});

  final Map<String, double> heat;
  final bool back;

  @override
  void paint(Canvas canvas, Size size) {
    // Coordenadas lógicas 100 × 200, centralizadas.
    final scale = (size.height / 200).clamp(0.0, size.width / 100);
    canvas.save();
    canvas.translate((size.width - 100 * scale) / 2, (size.height - 200 * scale) / 2);
    canvas.scale(scale);

    final base = Paint()..color = const Color(0xFF1B1A21);
    final outline = Paint()
      ..color = const Color(0xFF3A3746)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    // Silhueta
    final silhouette = Path()
      ..addOval(Rect.fromCenter(center: const Offset(50, 14), width: 18, height: 22)) // cabeça
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(45, 23, 10, 8), const Radius.circular(3))) // pescoço
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(30, 29, 40, 64), const Radius.circular(12))) // tronco
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(18, 32, 13, 34), const Radius.circular(6))) // braço e
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(69, 32, 13, 34), const Radius.circular(6))) // braço d
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(14, 64, 12, 32), const Radius.circular(6))) // antebraço e
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(74, 64, 12, 32), const Radius.circular(6))) // antebraço d
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(31, 90, 18, 56), const Radius.circular(8))) // coxa e
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(51, 90, 18, 56), const Radius.circular(8))) // coxa d
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(32, 146, 15, 46), const Radius.circular(7))) // perna e
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(53, 146, 15, 46), const Radius.circular(7))); // perna d
    canvas.drawPath(silhouette, base);
    canvas.drawPath(silhouette, outline);

    void region(String muscle, List<Rect> rects, {double radius = 5}) {
      final v = heat[muscle] ?? 0;
      final color = AppColors.heat(v);
      final paint = Paint()..color = v <= 0 ? const Color(0xFF2A2833) : color;
      for (final r in rects) {
        final rr = RRect.fromRectAndRadius(r, Radius.circular(radius));
        if (v > 0.5) {
          canvas.drawRRect(
            rr,
            Paint()
              ..color = color.withValues(alpha: 0.6)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
          );
        }
        canvas.drawRRect(rr, paint);
      }
    }

    if (!back) {
      region('traps', [const Rect.fromLTWH(38, 27, 8, 5), const Rect.fromLTWH(54, 27, 8, 5)], radius: 2);
      region('shoulders', [const Rect.fromLTWH(22, 32, 11, 11), const Rect.fromLTWH(67, 32, 11, 11)]);
      region('chest', [const Rect.fromLTWH(33, 34, 16, 14), const Rect.fromLTWH(51, 34, 16, 14)], radius: 6);
      region('biceps', [const Rect.fromLTWH(20, 45, 9, 18), const Rect.fromLTWH(71, 45, 9, 18)]);
      region('forearms', [const Rect.fromLTWH(16, 67, 8, 24), const Rect.fromLTWH(76, 67, 8, 24)]);
      region('abs', [const Rect.fromLTWH(41, 51, 18, 34)], radius: 6);
      region('quads', [const Rect.fromLTWH(33, 96, 13, 44), const Rect.fromLTWH(54, 96, 13, 44)], radius: 6);
      region('adductors', [const Rect.fromLTWH(45, 96, 4, 22), const Rect.fromLTWH(51, 96, 4, 22)], radius: 2);
      region('calves', [const Rect.fromLTWH(35, 152, 9, 30), const Rect.fromLTWH(56, 152, 9, 30)]);
    } else {
      region('traps', [const Rect.fromLTWH(38, 27, 24, 16)], radius: 6);
      region('shoulders', [const Rect.fromLTWH(22, 32, 11, 11), const Rect.fromLTWH(67, 32, 11, 11)]);
      region('back', [const Rect.fromLTWH(32, 44, 15, 26), const Rect.fromLTWH(53, 44, 15, 26)], radius: 6);
      region('lowerBack', [const Rect.fromLTWH(42, 70, 16, 16)], radius: 5);
      region('triceps', [const Rect.fromLTWH(20, 45, 9, 18), const Rect.fromLTWH(71, 45, 9, 18)]);
      region('forearms', [const Rect.fromLTWH(16, 67, 8, 24), const Rect.fromLTWH(76, 67, 8, 24)]);
      region('glutes', [const Rect.fromLTWH(33, 87, 16, 16), const Rect.fromLTWH(51, 87, 16, 16)], radius: 7);
      region('hamstrings', [const Rect.fromLTWH(33, 105, 13, 36), const Rect.fromLTWH(54, 105, 13, 36)], radius: 6);
      region('calves', [const Rect.fromLTWH(34, 150, 11, 30), const Rect.fromLTWH(55, 150, 11, 30)], radius: 6);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BodyPainter old) => old.heat != heat || old.back != back;
}
