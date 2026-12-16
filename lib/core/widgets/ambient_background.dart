import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Fundo do app: obsidiana com brilhos de lava e reflexo violeta, além de uma
/// poeira de brasas bem sutil. É estático (pintado uma vez) para não gastar
/// bateria.
class AmbientBackground extends StatelessWidget {
  const AmbientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness != Brightness.dark) return child;
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _AmbientPainter()))),
        child,
      ],
    );
  }
}

class _AmbientPainter extends CustomPainter {
  const _AmbientPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = AppColors.obsidian0);
    final m = math.max(size.width, size.height);

    void glow(Offset c, double r, Color color, double alpha) => canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = RadialGradient(colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)])
                .createShader(Rect.fromCircle(center: c, radius: r)),
        );

    glow(Offset(size.width * 1.05, -size.height * 0.05), m * 0.75, AppColors.sheen, 0.16);
    glow(Offset(-size.width * 0.15, size.height * 1.05), m * 0.8, AppColors.lava, 0.14);
    glow(Offset(size.width * 0.55, size.height * 0.55), m * 0.45, const Color(0xFFB0306A), 0.05);

    // Poeira de brasas
    final rnd = math.Random(7);
    final dust = Paint();
    final count = (size.width * size.height / 9000).clamp(40, 260).toInt();
    for (var i = 0; i < count; i++) {
      final o = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final warm = rnd.nextDouble() < 0.5;
      dust.color = (warm ? AppColors.ember : const Color(0xFFC9BAF5)).withValues(alpha: 0.05 + rnd.nextDouble() * 0.12);
      canvas.drawCircle(o, 0.6 + rnd.nextDouble() * 1.1, dust);
    }
  }

  @override
  bool shouldRepaint(_AmbientPainter oldDelegate) => false;
}
