import 'package:material_ui/material_ui.dart';

/// Breakpoints: celular (< 720), tablet (720–1100), desktop (≥ 1100 ou
/// janela larga no Windows).
abstract final class Responsive {
  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  static bool isDesktop(BuildContext context) => width(context) >= 900;
  static bool isWide(BuildContext context) => width(context) >= 1200;

  /// Número de colunas para grades de cards.
  static int columns(BuildContext context, {int mobile = 1, int tablet = 2, int desktop = 3}) {
    final w = width(context);
    if (w >= 1200) return desktop;
    if (w >= 720) return tablet;
    return mobile;
  }

  static EdgeInsets pagePadding(BuildContext context) =>
      isDesktop(context) ? const EdgeInsets.fromLTRB(36, 28, 36, 36) : const EdgeInsets.fromLTRB(14, 8, 14, 24);
}

/// Conteúdo de página centralizado com largura máxima confortável.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child, this.maxWidth = 1280});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
      );
}

/// Cabeçalho padrão de página.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.actions = const [], this.leading});

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final desktop = Responsive.isDesktop(context);
    return Padding(
      padding: EdgeInsets.only(bottom: desktop ? 20 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 8)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: desktop ? t.displaySmall : t.headlineLarge),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: t.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Grade responsiva simples (sem altura fixa).
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({super.key, required this.children, this.columns = 2, this.spacing = 14});
  final List<Widget> children;
  final int columns;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    if (columns <= 1) {
      return Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: spacing),
            children[i],
          ],
        ],
      );
    }
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += columns) {
      final slice = children.sublist(i, (i + columns).clamp(0, children.length));
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var j = 0; j < columns; j++) ...[
              if (j > 0) SizedBox(width: spacing),
              Expanded(child: j < slice.length ? slice[j] : const SizedBox()),
            ],
          ],
        ),
      ));
    }
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) SizedBox(height: spacing),
          rows[i],
        ],
      ],
    );
  }
}
