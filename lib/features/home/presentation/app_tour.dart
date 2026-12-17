import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../vulkan/presentation/vulkan_avatar.dart';

/// Guardado depois que a pergunta do tutorial já foi feita uma vez.
const kTourOfferedKey = 'tour_offered';

class _TourPage {
  const _TourPage(this.icon, this.title, this.text);
  final IconData? icon;
  final String title;
  final String text;
}

const _pages = [
  _TourPage(null, 'Oi! Eu sou o Vulkan', 'Em 1 minutinho te mostro onde fica cada coisa. Pode pular quando quiser.'),
  _TourPage(
    Icons.view_list_outlined,
    'Treinos',
    'Aqui ficam suas fichas: a lista de exercícios de cada dia. '
        'Você pode usar uma ficha pronta, montar a sua ou pedir uma para mim.',
  ),
  _TourPage(
    Icons.play_arrow_rounded,
    'Na hora de treinar',
    'Toque em Iniciar treino. Depois de cada série, anote o peso e as repetições e toque no ✓. '
        'O descanso conta sozinho. No fim, toque em Finalizar.',
  ),
  _TourPage(
    Icons.insights_outlined,
    'Sua evolução',
    'Em Progresso e Histórico você vê seus recordes, gráficos e todos os treinos que já fez. '
        'Em Corpo você anota seu peso e medidas. Viu um "?" em algum lugar? Toque nele que eu explico.',
  ),
  _TourPage(
    Icons.local_fire_department_outlined,
    'Fala comigo!',
    'Ficou com dúvida de treino ou alimentação? É só abrir a aba Vulkan e perguntar.',
  ),
];

/// Pergunta UMA vez se a pessoa quer o tutorial. Se disser não, nunca mais pergunta
/// (ele continua disponível em Configurações → Como usar o app).
Future<void> maybeOfferTour(BuildContext context, WidgetRef ref) async {
  final prefs = ref.read(sharedPreferencesProvider);
  if (prefs.getBool(kTourOfferedKey) ?? false) return;
  await prefs.setBool(kTourOfferedKey, true);
  if (!context.mounted) return;
  final want = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const VulkanAvatar(size: 90),
      title: const Text('Quer conhecer o app?'),
      content: const Text(
        'Posso te mostrar rapidinho como tudo funciona. Se preferir explorar sozinho, '
        'o tutorial fica em Configurações.',
        textAlign: TextAlign.center,
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Agora não')),
        FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Quero ver')),
      ],
    ),
  );
  if (want == true && context.mounted) await showAppTour(context);
}

Future<void> showAppTour(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const _TourDialog());

class _TourDialog extends StatefulWidget {
  const _TourDialog();

  @override
  State<_TourDialog> createState() => _TourDialogState();
}

class _TourDialogState extends State<_TourDialog> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final page = _pages[_i];
    final last = _i == _pages.length - 1;
    return AlertDialog(
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 110,
              child: Center(
                child: page.icon == null
                    ? const VulkanAvatar(size: 110)
                    : Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.lava.withValues(alpha: 0.14),
                          border: Border.all(color: AppColors.lava.withValues(alpha: 0.4)),
                        ),
                        child: Icon(page.icon, size: 36, color: AppColors.ember),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Text(page.title, style: t.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(page.text, style: t.bodyMedium, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var k = 0; k < _pages.length; k++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: k == _i ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: k == _i ? AppColors.lava : AppColors.obsidian4,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        if (!last) TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Pular')),
        if (_i > 0) TextButton(onPressed: () => setState(() => _i--), child: const Text('Voltar')),
        FilledButton(
          onPressed: last ? () => Navigator.of(context).pop() : () => setState(() => _i++),
          child: Text(last ? 'Bora!' : 'Próximo'),
        ),
      ],
    );
  }
}

/// Coloque no Início: dispara a pergunta depois que a tela aparece.
class TourOffer extends ConsumerStatefulWidget {
  const TourOffer({super.key});

  @override
  ConsumerState<TourOffer> createState() => _TourOfferState();
}

class _TourOfferState extends ConsumerState<TourOffer> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) maybeOfferTour(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
