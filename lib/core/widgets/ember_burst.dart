import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/haptics.dart';
import '../theme/app_colors.dart';

/// Celebração de recorde pessoal: explosão de brasas subindo com um selo
/// de lava. Mostrada como overlay por ~2,4 s.
class PrCelebration {
  static void show(BuildContext context, {required String title, required String subtitle}) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    Haptics.celebrate();
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _PrCelebrationView(
        title: title,
        subtitle: subtitle,
        onDone: () => entry.remove(),
      ),
    );
    overlay.insert(entry);
  }
}

class _PrCelebrationView extends StatefulWidget {
  const _PrCelebrationView({required this.title, required this.subtitle, required this.onDone});
  final String title;
  final String subtitle;
  final VoidCallback onDone;

  @override
  State<_PrCelebrationView> createState() => _PrCelebrationViewState();
}

class _PrCelebrationViewState extends State<_PrCelebrationView> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final List<_Ember> _embers;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random();
    _embers = List.generate(70, (_) => _Ember.random(rnd));
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
      ..forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final v = _c.value;
          final badgeIn = Curves.elasticOut.transform((v / 0.35).clamp(0, 1));
          final fadeOut = v > 0.8 ? 1 - (v - 0.8) / 0.2 : 1.0;
          return Opacity(
            opacity: fadeOut,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [AppColors.lava.withValues(alpha: 0.28 * (1 - v)), Colors.transparent],
                        radius: 0.9,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(child: CustomPaint(painter: _EmberPainter(_embers, v))),
                Center(
                  child: Transform.scale(
                    scale: 0.6 + 0.4 * badgeIn,
                    child: Material(
                      type: MaterialType.transparency,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
                        decoration: BoxDecoration(
                          color: AppColors.obsidian1.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.lava, width: 1.5),
                          boxShadow: [BoxShadow(color: AppColors.lava.withValues(alpha: 0.5), blurRadius: 40)],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ShaderMask(
                              shaderCallback: (r) => AppColors.lavaGradient.createShader(r),
                              child: const Icon(Icons.local_fire_department, size: 46, color: Colors.white),
                            ),
                            const SizedBox(height: 8),
                            Text('NOVO RECORDE', style: t.labelSmall?.copyWith(color: AppColors.ember, letterSpacing: 3)),
                            const SizedBox(height: 6),
                            Text(widget.title, style: t.headlineSmall, textAlign: TextAlign.center),
                            const SizedBox(height: 4),
                            Text(widget.subtitle, style: t.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Ember {
  _Ember(this.x, this.speed, this.size, this.drift, this.delay, this.hue);
  final double x, speed, size, drift, delay, hue;

  factory _Ember.random(math.Random r) => _Ember(
        r.nextDouble(),
        0.5 + r.nextDouble() * 0.9,
        1.5 + r.nextDouble() * 4,
        (r.nextDouble() - 0.5) * 0.25,
        r.nextDouble() * 0.35,
        r.nextDouble(),
      );
}

class _EmberPainter extends CustomPainter {
  _EmberPainter(this.embers, this.t);
  final List<_Ember> embers;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (final e in embers) {
      final local = ((t - e.delay) / (1 - e.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final y = size.height * (1.05 - local * e.speed);
      final x = size.width * (e.x + e.drift * local + math.sin(local * 9 + e.x * 20) * 0.015);
      final alpha = (1 - local).clamp(0.0, 1.0);
      final color = Color.lerp(AppColors.ember, AppColors.magma, e.hue)!.withValues(alpha: alpha);
      canvas.drawCircle(
        Offset(x, y),
        e.size * (1.2 - local * 0.6),
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
  }

  @override
  bool shouldRepaint(_EmberPainter old) => old.t != t;
}
