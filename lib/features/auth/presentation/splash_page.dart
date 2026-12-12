import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obsidian_logo.dart';

/// Exibida enquanto a sessão salva é verificada. O roteador decide o destino
/// (início, bloqueio ou login) sem mostrar a tela de login antes da hora.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.obsidian0,
        body: Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ObsidianLogo(size: 112, glow: 0.55 + 0.45 * _c.value),
                const SizedBox(height: 28),
                const ObsidianWordmark(showSlogan: false),
              ],
            ),
          ),
        ),
      );
}
