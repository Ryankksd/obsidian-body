import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';

/// Menu "Mais" do celular (no desktop tudo está na sidebar).
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  static const _items = [
    (Routes.exercises, 'Exercícios', 'Biblioteca com 150+ exercícios', Icons.menu_book_outlined),
    (Routes.history, 'Histórico', 'Calendário e sequência', Icons.calendar_month_outlined),
    (Routes.body, 'Corpo', 'Medidas e fotos de progresso', Icons.accessibility_new_outlined),
    (Routes.nutrition, 'Nutrição', 'Calorias, macros e água', Icons.restaurant_outlined),
    (Routes.tools, 'Ferramentas', 'Anilhas, aquecimento e 1RM', Icons.calculate_outlined),
    (Routes.achievements, 'Conquistas', 'Medalhas e resumos', Icons.military_tech_outlined),
    (Routes.settings, 'Configurações', 'Perfil, unidades, conta', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(
      padding: Responsive.pagePadding(context),
      children: [
        const PageHeader(title: 'Mais'),
        for (final (path, title, subtitle, icon) in _items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ObsidianCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              onTap: () => context.go(path),
              child: Row(
                children: [
                  Icon(icon, color: AppColors.ember),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Text(title, style: t.titleMedium), Text(subtitle, style: t.bodySmall)],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
