import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// O Vulkan: um pedacinho de obsidiana que nasceu do fogo do vulcão.
///
/// Corpo de vidro vulcânico escuro e brilhante, rachaduras de lava, olhos de
/// brasa e uma chaminha na cabeça. Animado: respira, pisca e a chama tremula.
/// Quando [thinking] é true, a chama cresce, os olhos olham para cima e
/// brasas sobem.
class VulkanAvatar extends StatefulWidget {
  const VulkanAvatar({super.key, this.size = 40, this.thinking = false, this.backdrop});

  final double size;
  final bool thinking;

  /// Círculo de fundo (padrão: só nos tamanhos pequenos, onde ele vira avatar).
  final bool? backdrop;

  @override
  State<VulkanAvatar> createState() => _VulkanAvatarState();
}

class _VulkanAvatarState extends State<VulkanAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 4));

  /// Avatares minúsculos (lista de mensagens) ficam parados para economizar
  /// bateria, a não ser que estejam "pensando".
  bool get _animate => widget.thinking || widget.size >= 40;

  @override
  void initState() {
    super.initState();
    if (_animate) _c.repeat();
  }

  @override
  void didUpdateWidget(VulkanAvatar old) {
    super.didUpdateWidget(old);
    if (_animate && !_c.isAnimating) {
      _c.repeat();
    } else if (!_animate && _c.isAnimating) {
      _c.stop();
      _c.value = 0;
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
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: VulkanMascotPainter(
                t: _c.value,
                thinking: widget.thinking,
                backdrop: widget.backdrop ?? widget.size < 64,
              ),
            ),
          ),
        ),
      );
}

class VulkanMascotPainter extends CustomPainter {
  VulkanMascotPainter({required this.t, this.thinking = false, this.backdrop = false});

  /// Fase da animação, de 0 a 1 (um ciclo de 4 s).
  final double t;
  final bool thinking;
  final bool backdrop;

  static const _glass0 = Color(0xFF5E527E);
  static const _glass1 = Color(0xFF221E2E);
  static const _glass2 = Color(0xFF0A090E);
  static const _eye = Color(0xFFFFB547);
  static const _eyeCore = Color(0xFFFFF1C7);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final tau = 2 * math.pi;
    final speed = thinking ? 2.0 : 1.0;
    final breath = math.sin(t * tau * speed);
    final flicker = 0.5 + 0.25 * math.sin(t * tau * 9) + 0.25 * math.sin(t * tau * 14 + 1.3);
    final glow = thinking ? 0.75 + 0.25 * math.sin(t * tau * 4) : 0.55 + 0.1 * breath;
    Offset p(double x, double y) => Offset(x * s, y * s);

    if (backdrop) {
      final c = p(0.5, 0.5);
      canvas.drawCircle(
        c,
        s / 2,
        Paint()
          ..shader = RadialGradient(
            colors: [Color.lerp(const Color(0xFF2A1A16), AppColors.lava, 0.12 * glow)!, AppColors.obsidian0],
            center: const Alignment(0, 0.1),
          ).createShader(Offset.zero & size),
      );
      canvas.drawCircle(
        c,
        s / 2 - 0.75,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Color.lerp(AppColors.obsidian4, AppColors.lava, thinking ? glow : 0.25)!,
      );
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: s / 2 - 1)));
      if (s < 50) {
        // Avatar minúsculo: aproxima no rosto para continuar legível.
        canvas.translate(-s * 0.12, -s * 0.02);
        canvas.scale(1.24);
      } else {
        // Encolhe o personagem para caber dentro do círculo.
        canvas.translate(s * 0.06, s * 0.09);
        canvas.scale(0.88);
      }
    }

    final bob = -0.018 * breath;
    final squash = 1 + 0.025 * breath;

    // Sombra no chão
    canvas.drawOval(
      Rect.fromCenter(center: p(0.5, 0.925), width: s * (0.5 - 0.04 * breath), height: s * 0.06),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.02),
    );
    // Brilho de lava refletido no chão
    canvas.drawOval(
      Rect.fromCenter(center: p(0.5, 0.92), width: s * 0.32, height: s * 0.035),
      Paint()
        ..color = AppColors.lava.withValues(alpha: 0.18 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.03),
    );

    // Pezinhos
    final footPaint = Paint()
      ..shader = const LinearGradient(colors: [Color(0xFF453C5E), Color(0xFF17141F)], begin: Alignment.topCenter, end: Alignment.bottomCenter)
          .createShader(Rect.fromLTWH(0, s * 0.8, s, s * 0.1));
    final footRim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.008
      ..color = const Color(0xFF9C8BD0).withValues(alpha: 0.18);
    for (final x in [0.38, 0.62]) {
      final r = Rect.fromCenter(center: p(x, 0.885), width: s * 0.16, height: s * 0.085);
      canvas.drawOval(r, footPaint);
      canvas.drawOval(r.deflate(s * 0.004), footRim);
    }

    canvas.save();
    // Respiração: o corpo sobe e "estica" levemente a partir dos pés.
    canvas.translate(0, bob * s);
    canvas.translate(s * 0.5, s * 0.86);
    canvas.scale(1 / squash, squash);
    canvas.translate(-s * 0.5, -s * 0.86);

    final body = RRect.fromRectAndCorners(
      Rect.fromLTRB(s * 0.17, s * 0.3, s * 0.83, s * 0.86),
      topLeft: Radius.circular(s * 0.3),
      topRight: Radius.circular(s * 0.3),
      bottomLeft: Radius.circular(s * 0.22),
      bottomRight: Radius.circular(s * 0.22),
    );

    // Bracinhos
    final armPaint = Paint()
      ..shader = const LinearGradient(colors: [Color(0xFF4A4066), Color(0xFF17141F)], begin: Alignment.topLeft, end: Alignment.bottomRight)
          .createShader(Rect.fromLTWH(0, s * 0.55, s, s * 0.2));
    final wave = thinking ? 0.0 : 0.03 * math.sin(t * tau * 2);
    canvas.save();
    canvas.translate(s * 0.18, s * 0.64);
    canvas.rotate(0.5 + wave);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: s * 0.09, height: s * 0.17), armPaint);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: s * 0.09, height: s * 0.17).deflate(s * 0.004), footRim);
    canvas.restore();
    canvas.save();
    canvas.translate(s * 0.82, s * 0.64);
    canvas.rotate(-0.5 - wave);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: s * 0.09, height: s * 0.17), armPaint);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: s * 0.09, height: s * 0.17).deflate(s * 0.004), footRim);
    canvas.restore();

    // Halo de calor atrás do corpo
    canvas.drawRRect(
      body.inflate(s * 0.015),
      Paint()
        ..color = AppColors.lava.withValues(alpha: 0.16 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.05),
    );

    // Corpo de obsidiana (vidro vulcânico)
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [_glass0, _glass1, _glass2],
          stops: [0, 0.45, 1],
          begin: Alignment(-0.8, -1),
          end: Alignment(0.8, 1),
        ).createShader(body.outerRect),
    );

    canvas.save();
    canvas.clipRRect(body);
    // Facetas lapidadas (reflexos geométricos do vidro)
    final facet = Paint()..color = Colors.white.withValues(alpha: 0.05);
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.17, s * 0.5)
        ..lineTo(s * 0.42, s * 0.3)
        ..lineTo(s * 0.62, s * 0.3)
        ..lineTo(s * 0.3, s * 0.62)
        ..close(),
      facet,
    );
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.83, s * 0.58)
        ..lineTo(s * 0.62, s * 0.86)
        ..lineTo(s * 0.83, s * 0.86)
        ..close(),
      Paint()..color = const Color(0xFF8E7BC2).withValues(alpha: 0.10),
    );
    // Brilho de calor vindo de baixo
    canvas.drawOval(
      Rect.fromCenter(center: p(0.5, 0.9), width: s * 0.7, height: s * 0.22),
      Paint()
        ..color = AppColors.lava.withValues(alpha: 0.22 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.06),
    );

    // Rachaduras de lava
    final crackGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = s * 0.05
      ..color = AppColors.lava.withValues(alpha: 0.35 * glow)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.025);
    final crack = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = s * 0.018
      ..shader = const LinearGradient(colors: [AppColors.ember, AppColors.lava])
          .createShader(Rect.fromLTWH(0, s * 0.3, s, s * 0.6));
    final crackRight = Path()
      ..moveTo(s * 0.83, s * 0.66)
      ..lineTo(s * 0.75, s * 0.7)
      ..lineTo(s * 0.77, s * 0.76)
      ..lineTo(s * 0.69, s * 0.82);
    final crackLeft = Path()
      ..moveTo(s * 0.26, s * 0.36)
      ..lineTo(s * 0.3, s * 0.42)
      ..lineTo(s * 0.25, s * 0.47);
    for (final c in [crackRight, crackLeft]) {
      canvas.drawPath(c, crackGlow);
      canvas.drawPath(c, crack);
    }

    // Reflexo especular (o vidro brilha)
    canvas.drawOval(
      Rect.fromCenter(center: p(0.36, 0.37), width: s * 0.2, height: s * 0.07),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.015),
    );
    canvas.drawCircle(p(0.28, 0.42), s * 0.012, Paint()..color = Colors.white.withValues(alpha: 0.5));
    canvas.restore();

    // Contorno de luz (borda do vidro)
    canvas.drawRRect(
      body.deflate(s * 0.004),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.012
        ..shader = LinearGradient(
          colors: [const Color(0xFFC9BAF5).withValues(alpha: 0.7), const Color(0xFF6E5FA0).withValues(alpha: 0.25), AppColors.lava.withValues(alpha: 0.55)],
          stops: const [0, 0.5, 1],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(body.outerRect),
    );

    // Bochechas
    final cheek = Paint()
      ..color = AppColors.lava.withValues(alpha: 0.32)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.025);
    canvas.drawOval(Rect.fromCenter(center: p(0.31, 0.65), width: s * 0.11, height: s * 0.06), cheek);
    canvas.drawOval(Rect.fromCenter(center: p(0.69, 0.65), width: s * 0.11, height: s * 0.06), cheek);

    // Olhos de brasa (piscam; olham para cima quando pensa)
    final blinkPhase = (t * 2) % 1;
    final blink = (blinkPhase > 0.9 && blinkPhase < 0.96) && !thinking ? 0.12 : 1.0;
    final look = thinking ? Offset(s * 0.02 * math.sin(t * tau * 2), -s * 0.03) : Offset.zero;
    for (final x in [0.39, 0.61]) {
      final c = p(x, 0.56) + look;
      final eyeRect = Rect.fromCenter(center: c, width: s * 0.095, height: s * 0.135 * blink);
      canvas.drawOval(
        eyeRect.inflate(s * 0.02),
        Paint()
          ..color = _eye.withValues(alpha: 0.5 * glow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.025),
      );
      canvas.drawOval(
        eyeRect,
        Paint()
          ..shader = const RadialGradient(colors: [_eyeCore, _eye, AppColors.lava], stops: [0, 0.55, 1])
              .createShader(eyeRect),
      );
      if (blink > 0.5) {
        canvas.drawCircle(c + Offset(-s * 0.013, -s * 0.025), s * 0.013, Paint()..color = Colors.white.withValues(alpha: 0.9));
      }
    }

    // Boquinha
    final mouthW = thinking ? 0.04 : 0.07;
    final mouth = Path()
      ..moveTo(s * (0.5 - mouthW / 2), s * 0.665)
      ..quadraticBezierTo(s * 0.5, s * (thinking ? 0.68 : 0.7), s * (0.5 + mouthW / 2), s * 0.665);
    canvas.drawPath(
      mouth,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s * 0.016
        ..color = _eye.withValues(alpha: 0.9),
    );

    // Chaminha na cabeça
    final flameH = s * (thinking ? 0.26 : 0.21) * (0.85 + 0.25 * flicker);
    final sway = s * 0.02 * math.sin(t * tau * 3 * speed);
    final base = p(0.5, 0.315);
    Path flamePath(double w, double h) => Path()
      ..moveTo(base.dx - w / 2, base.dy)
      ..cubicTo(base.dx - w * 0.75, base.dy - h * 0.45, base.dx - w * 0.1 + sway, base.dy - h * 0.6, base.dx + sway * 1.5, base.dy - h)
      ..cubicTo(base.dx + w * 0.15 + sway, base.dy - h * 0.6, base.dx + w * 0.8, base.dy - h * 0.45, base.dx + w / 2, base.dy)
      ..quadraticBezierTo(base.dx, base.dy + h * 0.12, base.dx - w / 2, base.dy)
      ..close();
    canvas.drawCircle(
      base - Offset(0, flameH * 0.45),
      flameH * 0.55,
      Paint()
        ..color = AppColors.lava.withValues(alpha: 0.35 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.05),
    );
    canvas.drawPath(
      flamePath(s * 0.2, flameH),
      Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.magma, AppColors.lava, AppColors.ember],
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
        ).createShader(Rect.fromLTWH(base.dx - s * 0.1, base.dy - flameH, s * 0.2, flameH)),
    );
    canvas.drawPath(
      flamePath(s * 0.09, flameH * 0.5),
      Paint()..color = _eyeCore.withValues(alpha: 0.9),
    );

    canvas.restore(); // respiração

    // Brasas subindo quando pensa
    if (thinking) {
      for (var i = 0; i < 6; i++) {
        final q = (t * 2 + i / 6) % 1;
        final x = s * (0.5 + math.sin((q + i) * 5) * 0.12);
        final y = s * (0.2 - q * 0.2) + bob * s;
        canvas.drawCircle(
          Offset(x, y),
          s * 0.018 * (1 - q),
          Paint()..color = Color.lerp(AppColors.ember, AppColors.magma, q)!.withValues(alpha: 1 - q),
        );
      }
    }

    if (backdrop) canvas.restore();
  }

  @override
  bool shouldRepaint(VulkanMascotPainter old) => old.t != t || old.thinking != thinking || old.backdrop != backdrop;
}
