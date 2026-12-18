import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/auth_controller.dart';
import '../../features/workouts/presentation/session_providers.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import 'ambient_background.dart';
import 'obsidian_logo.dart';
import 'responsive.dart';

class _NavItem {
  const _NavItem(this.path, this.label, this.icon, this.selectedIcon, {this.mobile = false});
  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool mobile;
}

const _items = [
  _NavItem(Routes.home, 'Início', Icons.home_outlined, Icons.home_rounded, mobile: true),
  _NavItem(Routes.workouts, 'Treinos', Icons.fitness_center_outlined, Icons.fitness_center, mobile: true),
  _NavItem(Routes.exercises, 'Exercícios', Icons.menu_book_outlined, Icons.menu_book),
  _NavItem(Routes.progress, 'Progresso', Icons.insights_outlined, Icons.insights, mobile: true),
  _NavItem(Routes.history, 'Histórico', Icons.calendar_month_outlined, Icons.calendar_month),
  _NavItem(Routes.body, 'Corpo', Icons.accessibility_new_outlined, Icons.accessibility_new),
  _NavItem(Routes.nutrition, 'Nutrição', Icons.restaurant_outlined, Icons.restaurant),
  _NavItem(Routes.vulkan, 'Vulkan', Icons.local_fire_department_outlined, Icons.local_fire_department, mobile: true),
  _NavItem(Routes.tools, 'Ferramentas', Icons.calculate_outlined, Icons.calculate),
  _NavItem(Routes.achievements, 'Conquistas', Icons.military_tech_outlined, Icons.military_tech),
  _NavItem(Routes.settings, 'Configurações', Icons.settings_outlined, Icons.settings),
];

const _mobileTabs = [Routes.home, Routes.workouts, Routes.progress, Routes.vulkan, Routes.more];

/// Estrutura principal: barra inferior no celular, sidebar no desktop.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  bool _isSelected(String path) => location == path || location.startsWith('$path/');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final desktop = Responsive.isDesktop(context);
    final active = ref.watch(activeSessionProvider).value;

    final shortcuts = <ShortcutActivator, VoidCallback>{
      for (var i = 0; i < 9 && i < _items.length; i++)
        SingleActivator(LogicalKeyboardKey(LogicalKeyboardKey.digit1.keyId + i), control: true): () =>
            context.go(_items[i].path),
      const SingleActivator(LogicalKeyboardKey.keyN, control: true): () => context.go(Routes.workouts),
      const SingleActivator(LogicalKeyboardKey.keyK, control: true): () => context.go(Routes.exercises),
      const SingleActivator(LogicalKeyboardKey.keyJ, control: true): () => context.go(Routes.vulkan),
      const SingleActivator(LogicalKeyboardKey.comma, control: true): () => context.go(Routes.settings),
    };

    final body = Column(
      children: [
        if (active != null && location != Routes.session) _ActiveSessionBanner(name: active.session.name),
        Expanded(child: child),
      ],
    );

    if (desktop) {
      return CallbackShortcuts(
        bindings: shortcuts,
        child: Focus(
          autofocus: true,
          child: AmbientBackground(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: Row(
                children: [
                  _Sidebar(isSelected: _isSelected),
                  const VerticalDivider(width: 1),
                  Expanded(child: body),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final tabIndex = _mobileTabs.indexWhere(_isSelected);
    final moreSelected = tabIndex < 0 && !_isSelected(Routes.home);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AmbientBackground(
      child: Scaffold(
        backgroundColor: dark ? Colors.transparent : null,
        body: SafeArea(bottom: false, child: body),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  colors: [
                    AppColors.sheen.withValues(alpha: 0.4),
                    const Color(0xFF2A2833),
                    AppColors.lava.withValues(alpha: 0.45),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.all(1),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(27),
                child: _MobileNav(
                  selectedIndex: tabIndex >= 0 ? tabIndex : (moreSelected ? 4 : 0),
                  onDestinationSelected: (i) => context.go(_mobileTabs[i]),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(Icons.home_rounded),
                      label: 'Início',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.fitness_center_outlined),
                      selectedIcon: Icon(Icons.fitness_center),
                      label: 'Treinos',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.insights_outlined),
                      selectedIcon: Icon(Icons.insights),
                      label: 'Progresso',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.local_fire_department_outlined),
                      selectedIcon: Icon(Icons.local_fire_department),
                      label: 'Vulkan',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.grid_view_outlined),
                      selectedIcon: Icon(Icons.grid_view_rounded),
                      label: 'Mais',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barra de navegação do celular, flutuante e de vidro.
class _MobileNav extends StatelessWidget {
  const _MobileNav({required this.selectedIndex, required this.onDestinationSelected, required this.destinations});

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<Widget> destinations;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Rótulos da barra não crescem com a fonte do sistema (senão "Progresso"
    // quebra em duas linhas nas telas estreitas).
    return MediaQuery.withNoTextScaling(
      child: NavigationBar(
      height: 66,
      backgroundColor: dark ? const Color(0xF2121117) : Colors.white,
      indicatorColor: AppColors.lava.withValues(alpha: 0.2),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      destinations: destinations,
      ),
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({required this.isSelected});
  final bool Function(String) isSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    return Container(
      width: 248,
      color: Theme.of(context).brightness == Brightness.dark ? const Color(0xCC0F0E13) : Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Row(
                children: [
                  const ObsidianLogo(size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'OBSIDIAN',
                            style: t.titleLarge?.copyWith(letterSpacing: 3, fontWeight: FontWeight.w800),
                          ),
                          Text('B O D Y', style: t.labelSmall?.copyWith(color: AppColors.ember, letterSpacing: 4)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (var i = 0; i < _items.length; i++)
                    _SidebarTile(
                      item: _items[i],
                      selected: isSelected(_items[i].path),
                      shortcut: i < 9 ? 'Ctrl+${i + 1}' : null,
                    ),
                ],
              ),
            ),
            if (user != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.obsidian3,
                      child: Text(
                        user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                        style: t.labelLarge?.copyWith(color: AppColors.ember),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name, style: t.titleSmall, overflow: TextOverflow.ellipsis),
                          Text(
                            user.isDemo ? 'Modo Demonstração' : user.email,
                            style: t.bodySmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({required this.item, required this.selected, this.shortcut});
  final _NavItem item;
  final bool selected;
  final String? shortcut;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final color = selected ? AppColors.lava : Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Tooltip(
        message: shortcut ?? '',
        waitDuration: const Duration(milliseconds: 700),
        child: Material(
          color: selected ? AppColors.lava.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.go(item.path),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 3,
                    height: 18,
                    margin: const EdgeInsets.only(right: 11),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.lava : Colors.transparent,
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: selected
                          ? [BoxShadow(color: AppColors.lava.withValues(alpha: 0.6), blurRadius: 8)]
                          : null,
                    ),
                  ),
                  Icon(selected ? item.selectedIcon : item.icon, size: 20, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.label,
                      style: t.titleSmall?.copyWith(color: selected ? Theme.of(context).colorScheme.onSurface : color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveSessionBanner extends StatelessWidget {
  const _ActiveSessionBanner({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go(Routes.session),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [AppColors.magma.withValues(alpha: 0.35), AppColors.obsidian1]),
            border: const Border(bottom: BorderSide(color: AppColors.lava, width: 0.6)),
          ),
          child: Row(
            children: [
              const Icon(Icons.local_fire_department, color: AppColors.ember, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Treino em andamento · $name', style: t.titleSmall, overflow: TextOverflow.ellipsis),
              ),
              Text('VOLTAR', style: t.labelSmall?.copyWith(color: AppColors.ember)),
              const Icon(Icons.chevron_right, color: AppColors.ember, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
