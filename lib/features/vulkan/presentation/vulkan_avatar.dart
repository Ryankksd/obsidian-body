import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Avatar do Vulkan: um cone vulcânico estilizado com cratera de magma.
/// Quando [thinking] é true, a lava pulsa e brasas sobem da cratera.
class VulkanAvatar extends StatefulWidget {
  const VulkanAvatar({super.key, this.size = 40, this.thinking = false});

  final double size;
  final bool thinking;

  @override
  State<VulkanAvatar> createState() => _VulkanAvatarState();
}

class _VulkanAvatarState extends State<VulkanAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    if (widget.thinking) _c.repeat();
  }

  @override
  void didUpdateWidget(VulkanAvatar old) {
    super.didUpdateWidget(old);
    if (widget.thinking && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.thinking && _c.isAnimating) {
      _c.animateTo(0, duration: const Duration(milliseconds: 300));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(painter: _VulkanPainter(_c.value, widget.thinking)),
        ),
      );
}

class _VulkanPainter extends CustomPainter {
  _VulkanPainter(this.t, this.thinking);
  final double t;
  final bool thinking;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final pulse = thinking ? (0.5 + 0.5 * math.sin(t * 2 * math.pi)) : 0.35;

    // Fundo circular de obsidiana
    final center = Offset(s / 2, s / 2);
    canvas.drawCircle(
      center,
      s / 2,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF2A2433), AppColors.obsidian0],
          center: Alignment(0, -0.3),
        ).createShader(Offset.zero & size),
    );
    canvas.drawCircle(
      center,
      s / 2 - 0.75,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Color.lerp(AppColors.obsidian4, AppColors.lava, pulse)!,
    );

    // Halo de magma pulsando
    canvas.drawCircle(
      Offset(s * 0.5, s * 0.42),
      s * (0.18 + 0.08 * pulse),
      Paint()
        ..color = AppColors.lava.withValues(alpha: 0.25 + 0.35 * pulse)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.08),
    );

    // Cone vulcânico
    final cone = Path()
      ..moveTo(s * 0.14, s * 0.80)
      ..lineTo(s * 0.40, s * 0.40)
      ..lineTo(s * 0.60, s * 0.40)
      ..lineTo(s * 0.86, s * 0.80)
      ..quadraticBezierTo(s * 0.5, s * 0.88, s * 0.14, s * 0.80)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF3A3548), Color(0xFF121116)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ).createShader(Offset.zero & size),
    );
    // Faceta iluminada
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.60, s * 0.40)
        ..lineTo(s * 0.86, s * 0.80)
        ..lineTo(s * 0.62, s * 0.82)
        ..close(),
      Paint()..color = AppColors.sheen.withValues(alpha: 0.18),
    );

    // Cratera e escorrimento de lava
    final lavaPaint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.ember, AppColors.lava, AppColors.magma],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, s * 0.36, s, s * 0.5));
    canvas.drawOval(Rect.fromCenter(center: Offset(s * 0.5, s * 0.41), width: s * 0.22, height: s * 0.06), lavaPaint);
    final flow = Path()
      ..moveTo(s * 0.47, s * 0.42)
      ..quadraticBezierTo(s * 0.44, s * 0.52, s * 0.47, s * 0.58)
      ..quadraticBezierTo(s * 0.50, s * 0.66, s * 0.45, s * (0.70 + 0.04 * pulse))
      ..lineTo(s * 0.49, s * (0.70 + 0.04 * pulse))
      ..quadraticBezierTo(s * 0.54, s * 0.62, s * 0.52, s * 0.55)
      ..quadraticBezierTo(s * 0.51, s * 0.48, s * 0.54, s * 0.42)
      ..close();
    canvas.drawPath(flow, lavaPaint);

    // Brasas subindo quando pensa
    if (thinking) {
      for (var i = 0; i < 5; i++) {
        final p = (t + i / 5) % 1;
        final x = s * (0.5 + math.sin((p + i) * 6) * 0.08);
        final y = s * (0.38 - p * 0.28);
        canvas.drawCircle(
          Offset(x, y),
          s * 0.022 * (1 - p),
          Paint()..color = Color.lerp(AppColors.ember, AppColors.magma, p)!.withValues(alpha: 1 - p),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_VulkanPainter old) => old.t != t || old.thinking != thinking;
}
