import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Logo OBSIDIAN BODY: uma pedra de obsidiana lapidada em facetas grandes,
/// grafite com o reflexo lilás do app na faceta do topo.
/// Desenhado em código — a mesma pintura gera o ícone e o splash.
class ObsidianLogo extends StatelessWidget {
  const ObsidianLogo({super.key, this.size = 96, this.glow = 1, this.background = false});

  final double size;

  /// Intensidade do reflexo (0..1), permite animar.
  final double glow;

  /// Mantido por compatibilidade: o logo é sempre o cristal inteiro.
  final bool background;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: ObsidianLogoPainter(glow: glow, background: background),
    ),
  );
}

class ObsidianLogoPainter extends CustomPainter {
  ObsidianLogoPainter({this.glow = 1, this.background = false, this.vivid = false});

  /// Intensidade do reflexo (0..1), permite animar.
  final double glow;
  final bool background;

  /// Mantido por compatibilidade com os geradores de assets.
  final bool vivid;

  /// Facetas: (pontos em 0..1, cor no alto, cor embaixo). Cores do app:
  /// obsidiana grafite + o reflexo lilás (sheen) na faceta do topo.
  static const List<(List<Offset>, Color, Color)> _facets = [
    (
      [Offset(0, 0), Offset(0.37, 0), Offset(0.37, 0.41), Offset(0.2, 0.69), Offset(0, 0.27)],
      Color(0xFF4A4562),
      Color(0xFF2A2834),
    ),
    ([Offset(0.37, 0), Offset(0.69, 0), Offset(0.63, 0.2), Offset(0.37, 0.41)], Color(0xFF9A8FDC), Color(0xFF5B5388)),
    ([Offset(0.69, 0), Offset(1, 0), Offset(1, 0.37), Offset(0.63, 0.2)], Color(0xFF5E577D), Color(0xFF34313F)),
    ([Offset(0, 0.27), Offset(0.2, 0.69), Offset(0, 0.53)], Color(0xFF2A2932), Color(0xFF1E1D24)),
    ([Offset(0, 0.53), Offset(0.2, 0.69), Offset(0.2, 1), Offset(0, 1)], Color(0xFF1C1C21), Color(0xFF0E0E12)),
    ([Offset(0.37, 0.41), Offset(0.81, 1), Offset(0.2, 1), Offset(0.2, 0.69)], Color(0xFF1E1D25), Color(0xFF08080A)),
    ([Offset(0.63, 0.2), Offset(1, 0.37), Offset(0.81, 1), Offset(0.37, 0.41)], Color(0xFF3C384E), Color(0xFF1A1A20)),
    ([Offset(1, 0.37), Offset(1, 1), Offset(0.81, 1)], Color(0xFF17171C), Color(0xFF08080A)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    final full = Offset.zero & Size.square(s);
    final shape = RRect.fromRectAndRadius(full, Radius.circular(s * 0.225));

    canvas.save();
    canvas.clipRRect(shape);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, s * 0.006)
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: 0.22);
    for (final (pts, top, bottom) in _facets) {
      final path = Path()..addPolygon([for (final p in pts) Offset(p.dx * s, p.dy * s)], true);
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, bottom],
          ).createShader(path.getBounds()),
      );
      // Aresta com luz fina: marca o corte do cristal.
      canvas.save();
      canvas.clipPath(path);
      canvas.drawPath(path.shift(Offset(0, s * 0.004)), edge);
      canvas.restore();
    }

    // Vinheta suave nas bordas.
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.2),
          radius: 0.9,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.35)],
          stops: const [0.6, 1],
        ).createShader(full),
    );
    // Reflexo de vidro no topo (pulsa com [glow]).
    canvas.drawPath(
      Path()..addPolygon([Offset(0.41 * s, 0.03 * s), Offset(0.5 * s, 0.03 * s), Offset(0.4 * s, 0.24 * s)], true),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18 * glow.clamp(0.0, 1.0))
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.006),
    );
    canvas.restore();

    canvas.drawRRect(
      shape.deflate(s * 0.004),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.008
        ..color = AppColors.sheen.withValues(alpha: 0.12),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(ObsidianLogoPainter old) => old.glow != glow || old.background != background || old.vivid != vivid;
}

/// Wordmark "OBSIDIAN BODY" com slogan opcional.
class ObsidianWordmark extends StatelessWidget {
  const ObsidianWordmark({super.key, this.showSlogan = true, this.scale = 1, this.center = true});

  final bool showSlogan;
  final double scale;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'OBSIDIAN',
          style: theme.textTheme.displaySmall?.copyWith(
            fontSize: 30 * scale,
            letterSpacing: 6 * scale,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          'B O D Y',
          style: theme.textTheme.labelLarge?.copyWith(
            fontSize: 13 * scale,
            letterSpacing: 7 * scale,
            color: AppColors.ember,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (showSlogan) ...[
          SizedBox(height: 12 * scale),
          Text(
            'Forje seu corpo.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
              fontSize: 15 * scale,
            ),
          ),
        ],
      ],
    );
  }
}
