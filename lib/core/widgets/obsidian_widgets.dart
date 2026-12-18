import 'package:material_ui/material_ui.dart';

import '../services/haptics.dart';
import '../theme/app_colors.dart';

/// Card de vidro de obsidiana: superfície translúcida, borda em gradiente
/// (reflexo violeta em cima, calor de lava embaixo) e, opcionalmente, um
/// brilho colorido no canto ([tint]) ou um fundo próprio ([gradient]).
class ObsidianCard extends StatelessWidget {
  const ObsidianCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.glow = false,
    this.margin,
    this.tint,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool glow;
  final EdgeInsetsGeometry? margin;
  final Color? tint;
  final Gradient? gradient;

  static const _radius = 22.0;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final outer = BorderRadius.circular(_radius);
    final inner = BorderRadius.circular(_radius - 1);
    final accent = tint ?? (glow ? AppColors.lava : null);
    // Celular: um pouco menos de respiro dentro dos cartões.
    final pad = MediaQuery.sizeOf(context).width < 600 ? padding * 0.8 : padding;

    final border = dark
        ? LinearGradient(
            colors: [
              (accent ?? const Color(0xFFB7A6E8)).withValues(alpha: glow ? 0.75 : 0.32),
              const Color(0xFF2A2833).withValues(alpha: 0.6),
              (glow ? AppColors.lava : const Color(0xFF2A2833)).withValues(alpha: glow ? 0.6 : 0.6),
            ],
            stops: const [0, 0.5, 1],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : const LinearGradient(colors: [Color(0xFFE2DED8), Color(0xFFE2DED8)]);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: outer,
        gradient: border,
        boxShadow: [
          if (glow || tint != null)
            BoxShadow(color: (accent ?? AppColors.lava).withValues(alpha: glow ? 0.25 : 0.1), blurRadius: 30, spreadRadius: -8),
          // Sem sombra escura: era quase invisível sobre o fundo preto e custava
          // um desfoque por cartão a cada quadro de rolagem.
        ],
      ),
      padding: const EdgeInsets.all(1),
      child: ClipRRect(
        borderRadius: inner,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: gradient ??
                (dark
                    ? const LinearGradient(
                        colors: [Color(0xE61E1C27), Color(0xE6131217), Color(0xF00D0D11)],
                        stops: [0, 0.55, 1],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null),
            color: dark || gradient != null ? null : Colors.white,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap == null
                  ? null
                  : () {
                      Haptics.tap();
                      onTap!();
                    },
              child: Stack(
                children: [
                  if (dark && accent != null)
                    Positioned(
                      top: -60,
                      left: -40,
                      child: IgnorePointer(
                        child: Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [accent.withValues(alpha: glow ? 0.22 : 0.16), accent.withValues(alpha: 0)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  Padding(padding: pad, child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão principal com gradiente de lava e brilho.
class LavaButton extends StatefulWidget {
  const LavaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;
  final bool compact;

  @override
  State<LavaButton> createState() => _LavaButtonState();
}

class _LavaButtonState extends State<LavaButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.loading;
    final height = widget.compact ? 44.0 : 54.0;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.loading)
          const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: Color(0xFF1A0A02)),
          )
        else if (widget.icon != null)
          Icon(widget.icon, size: 20, color: const Color(0xFF1A0A02)),
        if (widget.loading || widget.icon != null) const SizedBox(width: 10),
        Flexible(
          child: Text(
            widget.label,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: const Color(0xFF1A0A02),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTap: enabled
            ? () {
                Haptics.light();
                widget.onPressed!();
              }
            : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 110),
          child: AnimatedOpacity(
            opacity: enabled || widget.loading ? 1 : 0.45,
            duration: const Duration(milliseconds: 200),
            child: Container(
              height: height,
              width: widget.expand ? double.infinity : null,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                gradient: AppColors.lavaGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.lava.withValues(alpha: _pressed ? 0.25 : 0.4),
                    blurRadius: _pressed ? 10 : 22,
                    spreadRadius: -4,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Center(widthFactor: widget.expand ? null : 1, child: content),
            ),
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction, this.subtitle});

  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title.toUpperCase(), style: t.labelSmall?.copyWith(letterSpacing: 1.6)),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(subtitle!, style: t.titleLarge),
                ],
              ],
            ),
          ),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}

/// Estado vazio desenhado (com pedra apagada e chamada para ação).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
    this.art,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  /// Ilustração no lugar do ícone (ex.: o Vulkan).
  final Widget? art;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(compact ? 16 : 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (art != null)
                art!
              else
              Container(
                width: compact ? 56 : 76,
                height: compact ? 56 : 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(colors: [Color(0xFF2A2633), AppColors.obsidian1]),
                  border: Border.all(color: AppColors.obsidian4),
                ),
                child: Icon(icon, size: compact ? 26 : 34, color: AppColors.ember.withValues(alpha: 0.85)),
              ),
              SizedBox(height: compact ? 12 : 20),
              Text(title, style: compact ? t.titleMedium : t.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                message,
                style: t.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 20),
                LavaButton(label: actionLabel!, onPressed: onAction, expand: false, compact: true),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, this.message = 'Algo deu errado ao carregar.', this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.local_fire_department_outlined,
        title: 'A forja falhou',
        message: message,
        actionLabel: onRetry == null ? null : 'Tentar de novo',
        onAction: onRetry,
      );
}

/// Carregamento com brasa pulsando (em vez de spinner genérico).
class LoadingState extends StatefulWidget {
  const LoadingState({super.key, this.label});
  final String? label;

  @override
  State<LoadingState> createState() => _LoadingStateState();
}

class _LoadingStateState extends State<LoadingState> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (context, _) => Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color.lerp(AppColors.magma, AppColors.ember, _c.value),
                  boxShadow: [
                    BoxShadow(color: AppColors.lava.withValues(alpha: 0.3 + 0.4 * _c.value), blurRadius: 10 + 16 * _c.value),
                  ],
                ),
              ),
            ),
            if (widget.label != null) ...[
              const SizedBox(height: 16),
              Text(widget.label!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      );
}

/// Bloco de estatística compacto, com cor própria ([color]).
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.accent = false,
    this.caption,
    this.color,
    this.help,
  });

  final String label;
  final String value;
  final String? caption;

  /// Explicação simples do número (abre ao tocar no "?").
  final String? help;
  final IconData? icon;
  final bool accent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = color ?? (accent ? AppColors.lava : AppColors.textSecondary);
    return ObsidianCard(
      padding: const EdgeInsets.all(15),
      glow: accent,
      tint: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Ícone e "?" em cima; o rótulo ganha a linha inteira embaixo, para
          // não ser cortado em cartões estreitos (celular, duas colunas).
          Row(
            children: [
              if (icon != null)
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.withValues(alpha: 0.16),
                    border: Border.all(color: c.withValues(alpha: 0.35)),
                  ),
                  child: Icon(icon, size: 15, color: c),
                ),
              const Spacer(),
              if (help != null) HelpButton(title: label, text: help!, size: 14),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(label.toUpperCase(), style: t.labelSmall, maxLines: 1),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: t.headlineMedium?.copyWith(color: accent ? AppColors.ember : null),
            ),
          ),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(caption!, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ],
      ),
    );
  }
}

/// Selo de tag pequeno.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color, this.icon});
  final String text;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 12, color: c), const SizedBox(width: 4)],
          Text(text, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: c, letterSpacing: 0.3)),
        ],
      ),
    );
  }
}

/// Mostra um SnackBar padronizado.
void showSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline : Icons.local_fire_department,
              color: error ? AppColors.danger : AppColors.ember,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

/// Diálogo de confirmação padronizado.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirmar',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(
          style: destructive ? FilledButton.styleFrom(backgroundColor: AppColors.danger) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}


/// Abre uma explicação curta em linguagem simples.
Future<void> showHelp(BuildContext context, {required String title, required String text}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.lightbulb_outline, color: AppColors.ember),
      title: Text(title),
      content: Text(text, style: Theme.of(ctx).textTheme.bodyMedium),
      actions: [FilledButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Entendi'))],
    ),
  );
}

/// Pequeno "?" que explica um termo.
class HelpButton extends StatelessWidget {
  const HelpButton({super.key, required this.title, required this.text, this.size = 16});

  final String title;
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'O que é isso?',
      child: InkResponse(
        radius: 20,
        onTap: () => showHelp(context, title: title, text: text),
        // Ícone pequeno, mas área de toque confortável para o dedo.
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(Icons.help_outline_rounded, size: size, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

/// Texto longo recolhido, com "Ver mais" / "Ver menos".
class ExpandableText extends StatefulWidget {
  const ExpandableText(this.text, {super.key, this.maxLines = 3, this.style});

  final String text;
  final int maxLines;
  final TextStyle? style;

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? Theme.of(context).textTheme.bodySmall;
    return LayoutBuilder(
      builder: (context, c) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: widget.maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: c.maxWidth);
        final overflows = painter.didExceedMaxLines;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.text,
              style: style,
              maxLines: _open ? null : widget.maxLines,
              overflow: _open ? null : TextOverflow.ellipsis,
            ),
            if (overflows)
              GestureDetector(
                onTap: () => setState(() => _open = !_open),
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _open ? 'Ver menos' : 'Ver mais',
                    style: style?.copyWith(color: AppColors.ember, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
