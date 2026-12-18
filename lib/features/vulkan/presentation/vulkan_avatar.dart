import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// O Vulkan: um pedacinho de obsidiana que nasceu do fogo do vulcão e virou
/// treinador.
///
/// Mesmo estilo do logo: um cristal de obsidiana lapidado em facetas, grafite
/// com o reflexo lilás do app e arestas de luz, com olhos de brasa e lascas de
/// obsidiana girando atrás dele. Animado: flutua (esticando ao subir e achatando
/// ao descer), balança, inclina para onde olha e pisca. Quando [thinking] é
/// true, olha para cima, as lascas aceleram e solta faíscas de cristal.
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
  /// 6 s a 30 quadros por segundo.
  static const _frames = 180.0;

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

  // Pausa enquanto a tela rola: durante a rolagem nenhuma animação força o
  // celular a redesenhar a tela inteira, e a rolagem fica lisa.
  ValueListenable<bool>? _scrolling;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context)?.position.isScrollingNotifier;
    if (next != _scrolling) {
      _scrolling?.removeListener(_onScroll);
      _scrolling = next?..addListener(_onScroll);
    }
  }

  void _onScroll() {
    if (!_animate) return;
    if (_scrolling?.value ?? false) {
      _c.stop(canceled: false);
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _scrolling?.removeListener(_onScroll);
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
              // 30 quadros por segundo bastam e dividem o trabalho pela metade.
              t: (_c.value * _frames).floorToDouble() / _frames,
              pixelRatio: MediaQuery.devicePixelRatioOf(context),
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
  VulkanMascotPainter({required this.t, this.thinking = false, this.backdrop = false, this.pixelRatio = 2});

  /// Fase da animação, de 0 a 1 (um ciclo de 6 s).
  final double t;
  final bool thinking;
  final bool backdrop;

  /// Densidade da tela, para as imagens em cache saírem nítidas.
  final double pixelRatio;

  static const _tau = 2 * math.pi;

  // Mesma paleta do logo.
  static const _sheenHi = Color(0xFF9A8FDC);
  static const _sheenLo = Color(0xFF5B5388);
  static const _eyeCore = Color(0xFFFFE08A);

  static double _smooth(double x) {
    final v = x.clamp(0.0, 1.0);
    return v * v * (3 - 2 * v);
  }

  double _pulse(double c, double w) {
    final d = (t - c).abs();
    return d > w ? 0 : _smooth(1 - d / w);
  }

  /// Para onde os olhos olham: segura, move rápido, segura.
  Offset _look() {
    if (thinking) return Offset(0.5 + 0.1 * math.sin(t * _tau * 2), -0.8);
    const keys = <(double, Offset)>[
      (0.00, Offset(0, 0)),
      (0.20, Offset(0, 0)),
      (0.23, Offset(0.8, -0.1)),
      (0.42, Offset(0.8, -0.1)),
      (0.45, Offset(-0.7, 0.2)),
      (0.58, Offset(-0.7, 0.2)),
      (0.61, Offset(0, 0.1)),
      (1.00, Offset(0, 0)),
    ];
    for (var i = 0; i < keys.length - 1; i++) {
      final (a, pa) = keys[i];
      final (b, pb) = keys[i + 1];
      if (t >= a && t <= b) return Offset.lerp(pa, pb, _smooth((t - a) / (b - a)))!;
    }
    return Offset.zero;
  }

  static void _facet(Canvas canvas, List<Offset> pts, Color top, Color bottom, double s) {
    final path = Path()..addPolygon(pts, true);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ).createShader(path.getBounds()),
    );
    canvas.save();
    canvas.clipPath(path);
    canvas.drawPath(
      path.shift(Offset(0, s * 0.005)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, s * 0.007)
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.2),
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final glow = thinking ? 0.85 + 0.15 * math.sin(t * _tau * 6) : 0.75 + 0.15 * math.sin(t * _tau * 3);
    final bob = math.sin(t * _tau * 2) * 0.03;

    if (backdrop) {
      final c = Offset(s / 2, s / 2);
      canvas.drawCircle(c, s / 2, Paint()..color = AppColors.obsidian2);
      canvas.drawCircle(
        Offset(s * 0.5, s * 0.95),
        s * 0.55,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.lava.withValues(alpha: 0.25 * glow),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: Offset(s * 0.5, s * 0.95), radius: s * 0.55)),
      );
      canvas.drawCircle(
        c,
        s / 2 - s * 0.02,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, s * 0.03)
          ..color = AppColors.sheen.withValues(alpha: 0.7),
      );
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: s / 2 - s * 0.035)));
      if (s < 50) {
        // Avatar minúsculo: aproxima no rosto.
        canvas.translate(-s * 0.2, -s * 0.14);
        canvas.scale(1.4);
      } else {
        canvas.translate(s * 0.07, s * 0.06);
        canvas.scale(0.86);
      }
    }

    Offset p(double x, double y) => Offset(x * s, (y - 0.04) * s);
    final look = _look();

    // Sombra no chão (diminui quando ele sobe).
    // Círculo com degradê achatado na vertical (mais barato que desfoque).
    final shadowR = s * (0.27 - bob * 2);
    canvas.save();
    canvas.translate(s * 0.5, s * 0.965);
    canvas.scale(1, 0.12);
    canvas.drawCircle(
      Offset.zero,
      shadowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.black.withValues(alpha: 0.5 - bob * 3),
            Colors.black.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: shadowR)),
    );
    canvas.restore();

    // ------------------------------------------------ lascas de obsidiana em órbita
    // Giram atrás dele (o corpo esconde as que passam pela frente).
    final orbitSpeed = thinking ? 2.0 : 1.0;
    // 14 lascas pequenas, cada uma com fase, tamanho, altura e raio próprios
    // (sem pares simétricos, para não parecerem braços ou pernas).
    const shards = <(double, double, double, double)>[
      (0.00, 0.040, -0.30, 0.36),
      (0.07, 0.024, 0.18, 0.47),
      (0.15, 0.032, -0.05, 0.44),
      (0.22, 0.020, -0.38, 0.27),
      (0.30, 0.036, 0.10, 0.40),
      (0.37, 0.022, -0.18, 0.48),
      (0.44, 0.030, 0.26, 0.34),
      (0.52, 0.042, -0.24, 0.42),
      (0.59, 0.020, 0.02, 0.49),
      (0.66, 0.028, -0.34, 0.31),
      (0.73, 0.034, 0.20, 0.45),
      (0.80, 0.022, -0.10, 0.38),
      (0.87, 0.038, 0.30, 0.41),
      (0.94, 0.026, -0.42, 0.22),
    ];
    final shard = _shardImage(s * pixelRatio);
    for (final (ph, size, dy, rad) in shards) {
      final a = (t * orbitSpeed * (rad > 0.4 ? 1 : -1) + ph) * _tau;
      final depth = (math.sin(a) + 1) / 2; // 0 = fundo, 1 = frente
      final cx = 0.5 + math.cos(a) * rad;
      final cy = 0.55 + dy + math.sin(a) * 0.05 + math.sin((t + ph) * _tau * 3) * 0.015 + bob * 0.5;
      final k = size * 1.55 * (0.8 + 0.3 * depth);
      final c = Offset(cx * s, cy * s);
      final dim = (0.8 + 0.2 * depth);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a * 1.5 + ph * 4);
      canvas.drawImageRect(
        shard,
        Rect.fromLTWH(0, 0, shard.width.toDouble(), shard.height.toDouble()),
        Rect.fromCenter(center: Offset.zero, width: k * s * 1.3, height: k * s * 2),
        Paint()
          ..filterQuality = FilterQuality.low
          ..colorFilter = ColorFilter.mode(
            Color.fromRGBO((255 * dim).round(), (255 * dim).round(), (255 * dim).round(), 1),
            BlendMode.modulate,
          ),
      );
      canvas.restore();
    }

    // ------------------------------------------------ movimento do corpo
    // Flutua, estica ao subir e achata ao descer, balança e inclina para onde olha.
    final vel = math.cos(t * _tau * 2);
    final tilt = 0.05 * math.sin(t * _tau) + look.dx * 0.06;
    final pivot = Offset(s * 0.5, s * 0.58);
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy + bob * s);
    canvas.rotate(tilt);
    canvas.scale(1 - 0.018 * vel, 1 + 0.025 * vel);
    canvas.translate(-pivot.dx, -pivot.dy);

    // ------------------------------------------------ corpo (pedra de obsidiana)
    // O corpo é estático em relação ao próprio movimento: vem pronto do cache.
    final img = _bodyImage(s, pixelRatio);
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromLTWH(0, 0, s, s),
      Paint()..filterQuality = FilterQuality.medium,
    );

    // ------------------------------------------------ olhos de brasa
    final blink = math.max(_pulse(0.31, 0.022), math.max(_pulse(0.83, 0.02), _pulse(0.875, 0.02)));
    for (final ex in [0.405, 0.595]) {
      final ctr = p(ex + look.dx * 0.025, 0.6 + look.dy * 0.022);
      final open = thinking ? 0.55 : 1 - blink * 0.92;
      final eye = RRect.fromRectAndRadius(
        Rect.fromCenter(center: ctr, width: s * 0.075, height: s * 0.12 * open),
        Radius.circular(s * 0.04),
      );
      final halo = Rect.fromCenter(center: ctr, width: s * 0.2, height: s * (0.12 * open + 0.12));
      canvas.drawOval(
        halo,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.lava.withValues(alpha: 0.6 * glow),
              AppColors.lava.withValues(alpha: 0),
            ],
          ).createShader(halo),
      );
      canvas.drawRRect(
        eye,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_eyeCore, AppColors.ember, AppColors.lava],
          ).createShader(eye.outerRect),
      );
      if (open > 0.4) {
        canvas.drawCircle(
          ctr + Offset(-s * 0.012, -s * 0.025 * open),
          s * 0.011,
          Paint()..color = Colors.white.withValues(alpha: 0.9),
        );
      }
    }
    // Sorrisinho discreto (some quando pensa).
    if (!thinking) {
      canvas.drawPath(
        Path()
          ..moveTo(p(0.45, 0.715).dx, p(0.45, 0.715).dy)
          ..quadraticBezierTo(p(0.5, 0.745).dx, p(0.5, 0.745).dy, p(0.555, 0.71).dx, p(0.555, 0.71).dy),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, s * 0.016)
          ..strokeCap = StrokeCap.round
          ..color = AppColors.ember.withValues(alpha: 0.85),
      );
    } else {
      canvas.drawLine(
        p(0.47, 0.725),
        p(0.53, 0.72),
        Paint()
          ..strokeWidth = math.max(1, s * 0.014)
          ..strokeCap = StrokeCap.round
          ..color = AppColors.ember.withValues(alpha: 0.7),
      );
      // Faíscas em losango subindo.
      for (var i = 0; i < 4; i++) {
        final ph = (t * 2 + i / 4) % 1.0;
        final x = 0.5 + math.sin(i * 1.9 + ph * 4) * 0.1;
        final y = 0.12 - ph * 0.12;
        final d = s * 0.018 * (1 - ph);
        final c = p(x, y);
        canvas.drawPath(
          Path()
            ..addPolygon([c + Offset(0, -d), c + Offset(d * 0.6, 0), c + Offset(0, d), c + Offset(-d * 0.6, 0)], true),
          Paint()..color = Color.lerp(Colors.white, AppColors.sheen, ph)!.withValues(alpha: 1 - ph),
        );
      }
    }

    canvas.restore(); // movimento do corpo

    if (backdrop) canvas.restore();
  }

  static final _bodyCache = <int, ui.Image>{};
  static final _shardCache = <int, ui.Image>{};

  /// Corpo desenhado uma vez por tamanho e guardado como imagem.
  static ui.Image _bodyImage(double s, double ratio) {
    final px = (s * ratio).ceil().clamp(1, 1200);
    return _bodyCache[px] ??= () {
      if (_bodyCache.length > 12) _bodyCache.clear();
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec)..scale(px / s);
      _paintBody(canvas, s);
      return rec.endRecording().toImageSync(px, px);
    }();
  }

  /// Uma lasca desenhada uma vez por tamanho (as 14 reaproveitam a mesma).
  static ui.Image _shardImage(double px) {
    final w = (px * 0.09).ceil().clamp(4, 200), h = (w / 0.65).ceil();
    return _shardCache[w] ??= () {
      if (_shardCache.length > 12) _shardCache.clear();
      final rec = ui.PictureRecorder();
      final canvas = Canvas(rec);
      final cx = w * 0.48, cy = h / 2;
      final tp = Offset(cx, 0), o = Offset(w.toDouble(), cy), bt = Offset(cx, h.toDouble()), i = Offset(0, cy);
      final mid = Offset(cx, cy);
      final e = h * 7.0; // arestas na mesma espessura de antes
      _facet(canvas, [tp, mid, i], _sheenHi, _sheenLo, e);
      _facet(canvas, [tp, o, mid], const Color(0xFF5E577D), const Color(0xFF3C384E), e);
      _facet(canvas, [i, mid, bt], const Color(0xFF2E2C3A), const Color(0xFF17171C), e);
      _facet(canvas, [mid, o, bt], const Color(0xFF1E1D25), const Color(0xFF0C0C0F), e);
      return rec.endRecording().toImageSync(w, h);
    }();
  }

  static void _paintBody(Canvas canvas, double s) {
    Offset p(double x, double y) => Offset(x * s, (y - 0.04) * s);
    // Silhueta irregular de pedra lascada (assimétrica, com uma lasca na base).
    final top = p(0.54, 0.22), utl = p(0.33, 0.27), ul = p(0.17, 0.41), l = p(0.13, 0.59), bl = p(0.22, 0.8);
    final bt = p(0.46, 0.93), chip = p(0.6, 0.9), br = p(0.75, 0.83), r = p(0.87, 0.63), ur = p(0.84, 0.4);
    final utr = p(0.71, 0.27);
    final c1 = p(0.36, 0.44), c2 = p(0.66, 0.43), c3 = p(0.54, 0.35);
    final l2 = p(0.25, 0.62), r2 = p(0.77, 0.61), c4 = p(0.49, 0.79);
    final faces = <(List<Offset>, Color, Color)>[
      ([utl, ul, c1], _sheenHi, _sheenLo), // reflexo lilás
      ([top, utl, c1, c3], const Color(0xFF5C5585), const Color(0xFF34304A)),
      ([top, c3, c2, utr], const Color(0xFF3E3A52), const Color(0xFF1F1E27)),
      ([utr, c2, ur], const Color(0xFF2E2C3A), const Color(0xFF16161B)),
      ([ul, c1, l2, l], const Color(0xFF34313F), const Color(0xFF18181D)),
      ([ur, r, r2, c2], const Color(0xFF25242D), const Color(0xFF111114)),
      ([c1, c3, c2, r2, c4, l2], const Color(0xFF1C1B22), const Color(0xFF0B0B0E)), // rosto
      ([l, l2, c4, bl], const Color(0xFF17171C), const Color(0xFF09090B)),
      ([r, br, c4, r2], const Color(0xFF131317), const Color(0xFF070709)),
      ([bl, c4, bt], const Color(0xFF111114), const Color(0xFF060607)),
      ([c4, br, chip, bt], const Color(0xFF0E0E11), const Color(0xFF040405)),
    ];
    for (final (pts, a, b) in faces) {
      _facet(canvas, pts, a, b, s);
    }

    // Fratura conchoidal: ondinhas curvas típicas da obsidiana quebrada.
    void ripples(List<Offset> facet, Offset center, double r0, int n, double alpha) {
      canvas.save();
      canvas.clipPath(Path()..addPolygon(facet, true));
      for (var k = 0; k < n; k++) {
        canvas.drawCircle(
          center,
          s * (r0 + k * 0.045),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0.5, s * 0.004)
            ..color = Colors.white.withValues(alpha: alpha * (1 - k / n)),
        );
      }
      canvas.restore();
    }

    ripples([top, c3, c2, utr], p(0.74, 0.25), 0.06, 4, 0.16);
    ripples([ul, c1, l2, l], p(0.12, 0.62), 0.07, 4, 0.13);
    ripples([r, br, c4, r2], p(0.9, 0.86), 0.1, 4, 0.08);

    // Brilho iridescente (o reflexo de arco-íris discreto da obsidiana).
    final silhouette = Path()..addPolygon([top, utr, ur, r, br, chip, bt, bl, l, ul, utl], true);
    canvas.save();
    canvas.clipPath(silhouette);
    canvas.drawPath(
      Path()..addPolygon([p(0.6, 0.2), p(0.95, 0.42), p(0.9, 0.52), p(0.55, 0.3)], true),
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF7FA8FF).withValues(alpha: 0),
            const Color(0xFF9C8CFF).withValues(alpha: 0.22),
            const Color(0xFFE08CFF).withValues(alpha: 0.16),
            const Color(0xFFE08CFF).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromPoints(p(0.55, 0.2), p(0.95, 0.52)))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.01),
    );
    canvas.restore();

    // Borda: luz lilás em cima, some embaixo.
    canvas.drawPath(
      silhouette,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, s * 0.008)
        ..strokeJoin = StrokeJoin.round
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.sheen.withValues(alpha: 0.7), AppColors.sheen.withValues(alpha: 0)],
        ).createShader(silhouette.getBounds()),
    );
    // Reflexos de vidro afiados.
    final glare = Paint()..color = Colors.white.withValues(alpha: 0.55);
    canvas.drawPath(Path()..addPolygon([p(0.22, 0.42), p(0.31, 0.31), p(0.335, 0.32), p(0.25, 0.44)], true), glare);
    canvas.drawPath(
      Path()..addPolygon([p(0.6, 0.255), p(0.66, 0.265), p(0.6, 0.275)], true),
      glare..color = Colors.white.withValues(alpha: 0.4),
    );
  }

  @override
  bool shouldRepaint(VulkanMascotPainter old) =>
      old.t != t || old.thinking != thinking || old.backdrop != backdrop || old.pixelRatio != pixelRatio;
}
