import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// O Vulkan: um pedacinho de obsidiana que nasceu do fogo do vulcão e virou
/// treinador.
///
/// Corpo de vidro vulcânico com reflexo iridescente, chifrinhos de cristal,
/// cabelo de fogo, faixa de suor de atleta, olhos de brasa com pupilas e um
/// sorriso com brilho de lava. Animado: respira, pisca, olha em volta e o fogo
/// tremula. Quando [thinking] é true, o fogo cresce, ele olha para cima e
/// solta brasas.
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
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 6));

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
  Widget build(BuildContext context) => Semantics(
        label: 'Vulkan, seu treinador',
        image: true,
        child: SizedBox.square(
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
        ),
      );
}

class VulkanMascotPainter extends CustomPainter {
  VulkanMascotPainter({required this.t, this.thinking = false, this.backdrop = false});

  /// Fase da animação, de 0 a 1 (um ciclo de 6 s).
  final double t;
  final bool thinking;
  final bool backdrop;

  static const _glassTop = Color(0xFF6A5A9C);
  static const _glassMid = Color(0xFF2A2340);
  static const _glassDeep = Color(0xFF0C0A14);
  static const _crystal = Color(0xFF8F7CE0);
  static const _sclera = Color(0xFFFFF4E2);
  static const _iris = Color(0xFFFF8A2A);
  static const _pupil = Color(0xFF1A0E08);
  static const _yellow = Color(0xFFFFE08A);

  static const _tau = 2 * math.pi;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    Offset p(double x, double y) => Offset(x * s, y * s);
    final speed = thinking ? 2.0 : 1.0;
    final breath = math.sin(t * _tau * 1.5 * speed);
    final flicker = 0.5 + 0.25 * math.sin(t * _tau * 13) + 0.25 * math.sin(t * _tau * 21 + 1.3);
    final glow = thinking ? 0.8 + 0.2 * math.sin(t * _tau * 6) : 0.65 + 0.1 * breath;

    if (backdrop) {
      final c = p(0.5, 0.5);
      canvas.drawCircle(
        c,
        s / 2,
        Paint()
          ..shader = RadialGradient(
            colors: [Color.lerp(const Color(0xFF2B1B33), AppColors.lava, 0.18 * glow)!, const Color(0xFF0B0910)],
            center: const Alignment(0, 0.2),
          ).createShader(Offset.zero & size),
      );
      canvas.drawCircle(
        c,
        s / 2 - 0.75,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..shader = SweepGradient(
            colors: [AppColors.lava, _crystal, AppColors.ember, AppColors.lava],
            transform: GradientRotation(t * _tau),
          ).createShader(Offset.zero & size),
      );
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: s / 2 - 1.5)));
      if (s < 50) {
        // Avatar minúsculo: aproxima no rosto para continuar legível.
        canvas.translate(-s * 0.16, -s * 0.06);
        canvas.scale(1.32);
      } else {
        canvas.translate(s * 0.06, s * 0.1);
        canvas.scale(0.88);
      }
    }

    // ---------------------------------------------------------------- chão
    canvas.drawOval(
      Rect.fromCenter(center: p(0.5, 0.93), width: s * (0.52 - 0.04 * breath), height: s * 0.06),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.6)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.02),
    );
    canvas.drawOval(
      Rect.fromCenter(center: p(0.5, 0.925), width: s * 0.42, height: s * 0.05),
      Paint()
        ..color = AppColors.lava.withValues(alpha: 0.28 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.035),
    );

    // ---------------------------------------------------------------- pés
    for (final x in [0.385, 0.615]) {
      final r = Rect.fromCenter(center: p(x, 0.885), width: s * 0.17, height: s * 0.09);
      canvas.drawOval(
        r,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF4F4470), Color(0xFF15111F)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(r),
      );
      // sola de lava
      canvas.drawArc(
        r.deflate(s * 0.008),
        0.2,
        math.pi - 0.4,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.012
          ..color = AppColors.lava.withValues(alpha: 0.7),
      );
    }

    canvas.save();
    // Respiração: sobe e estica levemente a partir dos pés.
    final bob = -0.016 * breath;
    final squash = 1 + 0.022 * breath;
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

    // ---------------------------------------------------- fogo (atrás) e chifres
    final flameH = s * (thinking ? 0.3 : 0.24) * (0.85 + 0.25 * flicker);
    final sway = s * 0.022 * math.sin(t * _tau * 4 * speed);
    _flame(canvas, p(0.5, 0.33), s * 0.26, flameH, sway, glow, s, back: true);

    for (final side in [-1.0, 1.0]) {
      final base1 = p(0.5 + side * 0.13, 0.33);
      final base2 = p(0.5 + side * 0.25, 0.38);
      final tip = p(0.5 + side * 0.27, 0.17 + 0.006 * breath);
      final horn = Path()
        ..moveTo(base1.dx, base1.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(base2.dx, base2.dy)
        ..close();
      canvas.drawPath(
        horn,
        Paint()
          ..shader = LinearGradient(
            colors: const [Color(0xFFB8A8FF), _crystal, Color(0xFF2B2244)],
            stops: const [0, 0.35, 1],
            begin: Alignment(side * 0.3, -1),
            end: Alignment(-side * 0.2, 1),
          ).createShader(horn.getBounds()),
      );
      // faceta
      final mid = Offset((base1.dx + base2.dx) / 2, (base1.dy + base2.dy) / 2);
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(mid.dx, mid.dy)
          ..lineTo(base2.dx, base2.dy)
          ..close(),
        Paint()..color = Colors.black.withValues(alpha: 0.28),
      );
      canvas.drawCircle(tip + Offset(-side * s * 0.006, s * 0.02), s * 0.008, Paint()..color = Colors.white.withValues(alpha: 0.8));
    }

    // ---------------------------------------------------------------- braços
    final wave = thinking ? 0.0 : 0.06 * math.sin(t * _tau * 3);
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(s * (0.5 + side * 0.335), s * 0.62);
      canvas.rotate(side * -(0.75 + wave));
      final arm = Rect.fromCenter(center: Offset(0, s * 0.03), width: s * 0.11, height: s * 0.2);
      canvas.drawOval(
        arm,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFF7A6AAE), Color(0xFF2A2240)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(arm),
      );
      // munhequeira
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(0, s * 0.085), width: s * 0.112, height: s * 0.035),
          Radius.circular(s * 0.01),
        ),
        Paint()..color = AppColors.lava,
      );
      canvas.restore();
    }

    // ---------------------------------------------------------------- corpo
    canvas.drawRRect(
      body.inflate(s * 0.02),
      Paint()
        ..color = AppColors.lava.withValues(alpha: 0.22 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.06),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [_glassTop, _glassMid, _glassDeep],
          stops: [0, 0.42, 1],
          begin: Alignment(-0.7, -1),
          end: Alignment(0.6, 1),
        ).createShader(body.outerRect),
    );

    canvas.save();
    canvas.clipRRect(body);
    // Iridescência da obsidiana (reflexo arco-íris sutil)
    canvas.drawRect(
      body.outerRect,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF55E0FF).withValues(alpha: 0.0),
            const Color(0xFF55E0FF).withValues(alpha: 0.10),
            const Color(0xFFB36BFF).withValues(alpha: 0.14),
            const Color(0xFFFF6BA8).withValues(alpha: 0.0),
          ],
          stops: const [0.2, 0.45, 0.62, 0.85],
          begin: Alignment(-1 + 0.3 * math.sin(t * _tau), -1),
          end: const Alignment(1, 0.6),
        ).createShader(body.outerRect),
    );
    // Facetas lapidadas
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.17, s * 0.52)
        ..lineTo(s * 0.4, s * 0.3)
        ..lineTo(s * 0.58, s * 0.3)
        ..lineTo(s * 0.26, s * 0.66)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.06),
    );
    // Calor vindo de baixo
    canvas.drawOval(
      Rect.fromCenter(center: p(0.5, 0.92), width: s * 0.8, height: s * 0.26),
      Paint()
        ..color = AppColors.lava.withValues(alpha: 0.32 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.07),
    );

    // Rachaduras de lava
    final crackGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = s * 0.05
      ..color = AppColors.lava.withValues(alpha: 0.45 * glow)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.022);
    final crack = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = s * 0.017
      ..color = Color.lerp(AppColors.lava, _yellow, 0.35 * glow)!;
    for (final c in [
      Path()
        ..moveTo(s * 0.84, s * 0.64)
        ..lineTo(s * 0.76, s * 0.69)
        ..lineTo(s * 0.78, s * 0.75)
        ..lineTo(s * 0.7, s * 0.82)
        ..moveTo(s * 0.76, s * 0.69)
        ..lineTo(s * 0.71, s * 0.68),
      Path()
        ..moveTo(s * 0.16, s * 0.74)
        ..lineTo(s * 0.23, s * 0.77)
        ..lineTo(s * 0.22, s * 0.82),
    ]) {
      canvas.drawPath(c, crackGlow);
      canvas.drawPath(c, crack);
    }

    // Faixa de suor (atleta)
    final band = Rect.fromLTRB(s * 0.1, s * 0.365, s * 0.9, s * 0.43);
    canvas.drawRect(
      band,
      Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.magma, AppColors.lava, AppColors.ember, AppColors.lava],
          stops: [0, 0.35, 0.55, 1],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ).createShader(band),
    );
    canvas.drawRect(
      Rect.fromLTRB(band.left, band.top + s * 0.012, band.right, band.top + s * 0.02),
      Paint()..color = _yellow.withValues(alpha: 0.55),
    );
    canvas.drawRect(
      Rect.fromLTRB(band.left, band.bottom - s * 0.008, band.right, band.bottom),
      Paint()..color = Colors.black.withValues(alpha: 0.25),
    );
    // emblema: losango de obsidiana
    final em = p(0.5, 0.3975);
    canvas.drawPath(
      Path()
        ..moveTo(em.dx, em.dy - s * 0.024)
        ..lineTo(em.dx + s * 0.02, em.dy)
        ..lineTo(em.dx, em.dy + s * 0.024)
        ..lineTo(em.dx - s * 0.02, em.dy)
        ..close(),
      Paint()..color = const Color(0xFF1A1424),
    );

    // Reflexo especular do vidro
    canvas.drawOval(
      Rect.fromCenter(center: p(0.3, 0.5), width: s * 0.07, height: s * 0.14),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.012),
    );
    canvas.restore();

    // Contorno de luz
    canvas.drawRRect(
      body.deflate(s * 0.005),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.012
        ..shader = LinearGradient(
          colors: [
            const Color(0xFFD7CCFF).withValues(alpha: 0.75),
            const Color(0xFF6E5FA0).withValues(alpha: 0.2),
            AppColors.lava.withValues(alpha: 0.7),
          ],
          stops: const [0, 0.5, 1],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(body.outerRect),
    );

    // ---------------------------------------------------------------- rosto
    // Bochechas
    final cheek = Paint()
      ..color = const Color(0xFFFF5A5A).withValues(alpha: 0.35)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.022);
    canvas.drawOval(Rect.fromCenter(center: p(0.285, 0.665), width: s * 0.1, height: s * 0.055), cheek);
    canvas.drawOval(Rect.fromCenter(center: p(0.715, 0.665), width: s * 0.1, height: s * 0.055), cheek);

    // Olhar: passeia devagar; quando pensa, olha para cima.
    final lookPhase = (t * 1) % 1;
    final look = thinking
        ? Offset(s * 0.012 * math.sin(t * _tau * 3), -s * 0.022)
        : Offset(
            s * 0.016 * (lookPhase < 0.3 ? 0 : (lookPhase < 0.5 ? 1 : (lookPhase < 0.7 ? -1 : 0))),
            s * 0.004,
          );
    final blinkA = (t * 3) % 1;
    final blink = !thinking && blinkA > 0.93 && blinkA < 0.975 ? 0.1 : 1.0;

    for (final side in [-1.0, 1.0]) {
      final c = p(0.5 + side * 0.115, 0.545);
      final sclera = Rect.fromCenter(center: c, width: s * 0.135, height: s * 0.155 * blink);
      canvas.drawOval(
        sclera.inflate(s * 0.012),
        Paint()
          ..color = AppColors.ember.withValues(alpha: 0.45 * glow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.02),
      );
      canvas.drawOval(sclera, Paint()..color = _sclera);
      if (blink > 0.5) {
        canvas.save();
        canvas.clipPath(Path()..addOval(sclera));
        final ic = c + look + Offset(-side * s * 0.006, s * 0.008);
        canvas.drawCircle(
          ic,
          s * 0.05,
          Paint()
            ..shader = const RadialGradient(colors: [_yellow, _iris, AppColors.magma], stops: [0, 0.55, 1])
                .createShader(Rect.fromCircle(center: ic, radius: s * 0.05)),
        );
        canvas.drawCircle(ic, s * 0.026, Paint()..color = _pupil);
        canvas.drawCircle(ic + Offset(-s * 0.016, -s * 0.018), s * 0.014, Paint()..color = Colors.white);
        canvas.drawCircle(ic + Offset(s * 0.015, s * 0.014), s * 0.006, Paint()..color = Colors.white.withValues(alpha: 0.8));
        canvas.restore();
      }
      // Sobrancelha com atitude
      final browLift = thinking ? -s * 0.018 : 0.0;
      final b0 = p(0.5 + side * 0.07, 0.462) + Offset(0, browLift);
      final b1 = p(0.5 + side * 0.165, 0.456) + Offset(0, browLift);
      final bc = p(0.5 + side * 0.118, 0.443) + Offset(0, browLift);
      canvas.drawPath(
        Path()
          ..moveTo(b0.dx, b0.dy)
          ..quadraticBezierTo(bc.dx, bc.dy, b1.dx, b1.dy),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = s * 0.022
          ..color = const Color(0xFF120D1A),
      );
    }

    // Boca
    if (thinking) {
      canvas.drawOval(
        Rect.fromCenter(center: p(0.5, 0.675), width: s * 0.045, height: s * 0.05),
        Paint()..color = const Color(0xFF2A0D05),
      );
    } else {
      final mouth = Path()
        ..moveTo(s * 0.43, s * 0.65)
        ..quadraticBezierTo(s * 0.5, s * 0.66, s * 0.57, s * 0.65)
        ..quadraticBezierTo(s * 0.565, s * 0.715, s * 0.5, s * 0.72)
        ..quadraticBezierTo(s * 0.435, s * 0.715, s * 0.43, s * 0.65)
        ..close();
      canvas.drawPath(mouth, Paint()..color = const Color(0xFF2A0D05));
      canvas.save();
      canvas.clipPath(mouth);
      // língua de lava
      canvas.drawCircle(
        p(0.5, 0.735),
        s * 0.045,
        Paint()
          ..shader = const RadialGradient(colors: [_yellow, AppColors.lava])
              .createShader(Rect.fromCircle(center: p(0.5, 0.735), radius: s * 0.045)),
      );
      // dentinho
      canvas.drawRect(Rect.fromLTWH(s * 0.475, s * 0.65, s * 0.05, s * 0.018), Paint()..color = _sclera);
      canvas.restore();
    }

    // ---------------------------------------------------- fogo (frente)
    _flame(canvas, p(0.5, 0.33), s * 0.26, flameH, sway, glow, s, back: false);

    canvas.restore(); // respiração

    // Brasas subindo quando pensa
    if (thinking) {
      for (var i = 0; i < 7; i++) {
        final q = (t * 3 + i / 7) % 1;
        final x = s * (0.5 + math.sin((q + i) * 5) * 0.16);
        final y = s * (0.16 - q * 0.16) + bob * s;
        canvas.drawCircle(
          Offset(x, y),
          s * 0.018 * (1 - q),
          Paint()..color = Color.lerp(_yellow, AppColors.magma, q)!.withValues(alpha: 1 - q),
        );
      }
    }

    if (backdrop) canvas.restore();
  }

  /// Cabelo de fogo com três línguas. A parte de trás fica atrás dos chifres e
  /// do corpo; o núcleo claro é desenhado na frente.
  void _flame(Canvas canvas, Offset base, double width, double h, double sway, double glow, double s, {required bool back}) {
    Path tongue(double cx, double w, double height, double lean) => Path()
      ..moveTo(cx - w / 2, base.dy)
      ..cubicTo(cx - w * 0.7, base.dy - height * 0.45, cx - w * 0.05 + lean, base.dy - height * 0.65, cx + lean * 1.6, base.dy - height)
      ..cubicTo(cx + w * 0.2 + lean, base.dy - height * 0.6, cx + w * 0.75, base.dy - height * 0.4, cx + w / 2, base.dy)
      ..close();

    if (back) {
      canvas.drawCircle(
        base - Offset(0, h * 0.4),
        h * 0.7,
        Paint()
          ..color = AppColors.lava.withValues(alpha: 0.4 * glow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.06),
      );
      final shader = const LinearGradient(
        colors: [AppColors.magma, AppColors.lava, AppColors.ember],
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
      ).createShader(Rect.fromLTWH(base.dx - width, base.dy - h, width * 2, h));
      final paint = Paint()..shader = shader;
      canvas.drawPath(tongue(base.dx - width * 0.28, width * 0.42, h * 0.7, sway * 0.6 - s * 0.012), paint);
      canvas.drawPath(tongue(base.dx + width * 0.28, width * 0.42, h * 0.72, sway * 0.6 + s * 0.012), paint);
      canvas.drawPath(tongue(base.dx, width * 0.6, h, sway), paint);
    } else {
      canvas.drawPath(
        tongue(base.dx, width * 0.28, h * 0.55, sway * 0.7).shift(Offset(0, -s * 0.03)),
        Paint()
          ..shader = const LinearGradient(
            colors: [AppColors.ember, _yellow, Color(0xFFFFFBEA)],
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
          ).createShader(Rect.fromLTWH(base.dx - width, base.dy - h, width * 2, h)),
      );
    }
  }

  @override
  bool shouldRepaint(VulkanMascotPainter old) => old.t != t || old.thinking != thinking || old.backdrop != backdrop;
}
