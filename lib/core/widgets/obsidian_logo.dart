import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Logo OBSIDIAN BODY: uma pedra de obsidiana lapidada em forma de anilha
/// hexagonal facetada, com furo central e uma fissura de lava atravessando.
/// Desenhado em código — a mesma pintura gera o ícone e o splash.
class ObsidianLogo extends StatelessWidget {
  const ObsidianLogo({super.key, this.size = 96, this.glow = 1, this.background = false});

  final double size;

  /// Intensidade do brilho da fissura (0..1), permite animar.
  final double glow;

  /// Desenha o fundo quadrado arredondado (para ícone de app).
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

  final double glow;
  final bool background;

  /// Versão mais clara e brilhante, para o ícone do app (barra de tarefas,
  /// tela inicial do celular), onde a versão escura some.
  final bool vivid;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);

    if (background) {
      final bg = RRect.fromRectAndRadius(Offset.zero & Size.square(s), Radius.circular(s * 0.22));
      canvas.drawRRect(
        bg,
        Paint()
          ..shader =
              (vivid
                      ? const RadialGradient(
                          colors: [Color(0xFF6A2A14), Color(0xFF2E1F3E), Color(0xFF16121F)],
                          stops: [0, 0.55, 1],
                          center: Alignment(0, 0.15),
                          radius: 0.95,
                        )
                      : const RadialGradient(
                          colors: [Color(0xFF1D1B26), AppColors.obsidian0],
                          center: Alignment(-0.3, -0.4),
                          radius: 1.1,
                        ))
                  .createShader(Offset.zero & Size.square(s)),
      );
      final k = vivid ? 0.82 : 0.72;
      canvas.translate(s * (1 - k) / 2, s * (1 - k) / 2);
      canvas.scale(k);
    }

    final c = Offset(s / 2, s / 2);
    final rOuter = s * 0.46;
    final rInner = s * 0.16;

    // Vértices do hexágono externo (pedra lapidada) e interno (furo da anilha).
    List<Offset> hex(double r, double rot) => List.generate(6, (i) {
      final a = rot + i * math.pi / 3;
      return c + Offset(math.cos(a), math.sin(a)) * r;
    });
    final outer = hex(rOuter, -math.pi / 2);
    final inner = hex(rInner, -math.pi / 2);

    // Halo de lava
    if (glow > 0) {
      canvas.drawCircle(
        c,
        rOuter * 1.02,
        Paint()
          ..color = AppColors.lava.withValues(alpha: (vivid ? 0.55 : 0.18) * glow)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.08),
      );
    }

    // Facetas: cada trapézio entre o hexágono externo e o interno recebe um
    // tom diferente, simulando a luz batendo no vidro vulcânico.
    final facetShades = vivid
        ? const [
            Color(0xFF8676C8),
            Color(0xFF5E5194),
            Color(0xFF3B335F),
            Color(0xFF28223F),
            Color(0xFF443B6E),
            Color(0xFF6F62AE),
          ]
        : const [
            Color(0xFF3A3648), // topo-direita (mais iluminada, reflexo frio)
            Color(0xFF24222E),
            Color(0xFF15141B),
            Color(0xFF0D0D11),
            Color(0xFF1A1922),
            Color(0xFF2C2938),
          ];
    for (var i = 0; i < 6; i++) {
      final path = Path()
        ..moveTo(outer[i].dx, outer[i].dy)
        ..lineTo(outer[(i + 1) % 6].dx, outer[(i + 1) % 6].dy)
        ..lineTo(inner[(i + 1) % 6].dx, inner[(i + 1) % 6].dy)
        ..lineTo(inner[i].dx, inner[i].dy)
        ..close();
      canvas.drawPath(path, Paint()..color = facetShades[i]);
      // Brilho vítreo
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            colors: [
              AppColors.sheen.withValues(alpha: i == 0 || i == 5 ? 0.22 : 0.06),
              Colors.transparent,
            ],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ).createShader(Offset.zero & Size.square(s)),
      );
    }

    // Arestas finas das facetas
    final edge = Paint()
      ..color = vivid ? const Color(0xFFB9ADF5).withValues(alpha: 0.6) : const Color(0xFF4A4560).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.006;
    for (var i = 0; i < 6; i++) {
      canvas.drawLine(outer[i], inner[i], edge);
    }
    canvas.drawPath(Path()..addPolygon(outer, true), edge..strokeWidth = s * 0.01);
    canvas.drawPath(Path()..addPolygon(inner, true), edge..strokeWidth = s * 0.008);

    // Furo central
    canvas.drawPath(Path()..addPolygon(inner, true), Paint()..color = AppColors.obsidian0);

    // Fissura de lava: do topo-esquerda ao furo e do furo à base-direita.
    if (glow > 0) {
      final crack = Path()
        ..moveTo(c.dx - s * 0.20, c.dy - s * 0.40)
        ..lineTo(c.dx - s * 0.13, c.dy - s * 0.30)
        ..lineTo(c.dx - s * 0.16, c.dy - s * 0.24)
        ..lineTo(c.dx - s * 0.09, c.dy - s * 0.15)
        ..moveTo(c.dx + s * 0.09, c.dy + s * 0.14)
        ..lineTo(c.dx + s * 0.15, c.dy + s * 0.22)
        ..lineTo(c.dx + s * 0.12, c.dy + s * 0.28)
        ..lineTo(c.dx + s * 0.21, c.dy + s * 0.39);
      canvas.drawPath(
        crack,
        Paint()
          ..color = AppColors.lava.withValues(alpha: 0.85 * glow)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * (vivid ? 0.075 : 0.05)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.025),
      );
      canvas.drawPath(
        crack,
        Paint()
          ..shader = const LinearGradient(colors: [AppColors.ember, AppColors.lava, AppColors.magma])
              .createShader(Offset.zero & Size.square(s))
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * (vivid ? 0.03 : 0.018)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      // Brilho interno do furo (calor que vem de dentro)
      canvas.drawPath(
        Path()..addPolygon(inner, true),
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.lava.withValues(alpha: (vivid ? 0.9 : 0.45) * glow),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: c, radius: rInner)),
      );
    }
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
