import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obsidian_logo.dart';
import '../../../core/widgets/responsive.dart';

/// Layout das telas de autenticação: no desktop, painel de marca à esquerda
/// e formulário à direita; no celular, formulário em coluna.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.child, this.showBack = false});

  final Widget child;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final desktop = Responsive.isDesktop(context);
    final form = SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: child),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: AppColors.obsidian0,
      appBar: showBack ? AppBar(leading: const BackButton()) : null,
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          const Positioned.fill(child: _MagmaBackdrop()),
          if (desktop)
            Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(
                      border: Border(right: BorderSide(color: Color(0xFF1F1E26))),
                    ),
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ObsidianLogo(size: 180),
                          SizedBox(height: 36),
                          ObsidianWordmark(scale: 1.4),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(child: form),
              ],
            )
          else
            form,
        ],
      ),
    );
  }
}

class _MagmaBackdrop extends StatelessWidget {
  const _MagmaBackdrop();

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _BackdropPainter());
}

class _BackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.obsidian0);
    // Brilho de lava vindo de baixo
    canvas.drawCircle(
      Offset(size.width * 0.15, size.height * 1.05),
      math.max(size.width, size.height) * 0.55,
      Paint()
        ..shader = RadialGradient(
          colors: [AppColors.magma.withValues(alpha: 0.32), Colors.transparent],
        ).createShader(Rect.fromCircle(
          center: Offset(size.width * 0.15, size.height * 1.05),
          radius: math.max(size.width, size.height) * 0.55,
        )),
    );
    // Reflexo frio de obsidiana no topo
    canvas.drawCircle(
      Offset(size.width * 0.9, -size.height * 0.1),
      math.max(size.width, size.height) * 0.5,
      Paint()
        ..shader = RadialGradient(
          colors: [AppColors.sheen.withValues(alpha: 0.12), Colors.transparent],
        ).createShader(Rect.fromCircle(
          center: Offset(size.width * 0.9, -size.height * 0.1),
          radius: math.max(size.width, size.height) * 0.5,
        )),
    );
    // Facetas sutis
    final facet = Paint()
      ..color = Colors.white.withValues(alpha: 0.018)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..moveTo(0, size.height * 0.3)
      ..lineTo(size.width * 0.4, 0)
      ..moveTo(size.width * 0.2, size.height)
      ..lineTo(size.width, size.height * 0.35)
      ..moveTo(size.width * 0.55, size.height)
      ..lineTo(size.width, size.height * 0.7);
    canvas.drawPath(path, facet);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Banner de mensagem nas telas de autenticação.
class AuthBanner extends StatelessWidget {
  const AuthBanner(this.message, {super.key, this.success = false});
  final String message;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final color = success ? AppColors.success : AppColors.danger;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(success ? Icons.check_circle_outline : Icons.info_outline, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

String? validatePassword(String? v) {
  if (v == null || v.length < 8) return 'Mínimo de 8 caracteres';
  if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) return 'Use letras e números';
  return null;
}
