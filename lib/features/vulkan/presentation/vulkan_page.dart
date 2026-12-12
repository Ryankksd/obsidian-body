import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../../data/db/app_database.dart';
import '../../settings/data/profile_repository.dart';
import '../../workouts/data/routine_repository.dart';
import '../../workouts/domain/routine_plan.dart';
import '../data/vulkan_repository.dart';
import 'vulkan_avatar.dart';
import 'vulkan_controller.dart';

const kVulkanSuggestions = [
  'Monte uma ficha Push Pull Legs para hipertrofia',
  'Analise minha evolução das últimas semanas',
  'Quando devo subir a carga no supino?',
  'Tô sem barra hoje, como adapto o treino?',
  'Quanta proteína eu preciso por dia?',
  'Estou estagnado no agachamento. E agora?',
];

/// Aba exclusiva do Vulkan, o mascote de obsidiana que treina você.
class VulkanPage extends ConsumerWidget {
  const VulkanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final desktop = Responsive.isDesktop(context);
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, 1.4),
          radius: 1.3,
          colors: [Color(0x33C2360C), Colors.transparent],
        ),
      ),
      child: desktop
          ? const Row(
              children: [
                SizedBox(width: 300, child: _ConversationList()),
                VerticalDivider(width: 1),
                Expanded(child: _ChatView()),
              ],
            )
          : const _ChatView(),
    );
  }
}

class _ConversationList extends ConsumerWidget {
  const _ConversationList({this.onSelected});
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convs = ref.watch(vulkanConversationsProvider).value ?? const [];
    final current = ref.watch(vulkanChatProvider).conversationId;
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: FilledButton.icon(
            onPressed: () {
              ref.read(vulkanChatProvider.notifier).newConversation();
              onSelected?.call();
            },
            icon: const Icon(Icons.add),
            label: const Text('Nova conversa'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Text('CONVERSAS', style: t.labelSmall),
        ),
        Expanded(
          child: convs.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text('Suas conversas com o Vulkan ficam salvas aqui.', style: t.bodySmall),
                )
              : ListView.builder(
                  itemCount: convs.length,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemBuilder: (context, i) {
                    final c = convs[i];
                    final selected = c.id == current;
                    return ListTile(
                      dense: true,
                      selected: selected,
                      selectedTileColor: AppColors.lava.withValues(alpha: 0.08),
                      selectedColor: AppColors.ember,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      leading: const Icon(Icons.chat_bubble_outline, size: 18),
                      title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(Fmt.dayMonth(c.updatedAt)),
                      onTap: () {
                        ref.read(vulkanChatProvider.notifier).openConversation(c.id);
                        onSelected?.call();
                      },
                      trailing: IconButton(
                        tooltip: 'Apagar conversa',
                        icon: const Icon(Icons.delete_outline, size: 18),
                        onPressed: () async {
                          final ok = await confirmDialog(context, title: 'Apagar conversa?', message: c.title, confirmLabel: 'Apagar', destructive: true);
                          if (!ok) return;
                          await ref.read(vulkanRepositoryProvider).deleteConversation(c.id);
                          if (selected) ref.read(vulkanChatProvider.notifier).newConversation();
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ChatView extends ConsumerStatefulWidget {
  const _ChatView();

  @override
  ConsumerState<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<_ChatView> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  void _send([String? text]) {
    final value = text ?? _input.text;
    if (value.trim().isEmpty) return;
    _input.clear();
    ref.read(vulkanChatProvider.notifier).send(value);
    _scrollToEnd();
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(vulkanChatProvider);
    final messages = chat.conversationId == null
        ? const <VulkanMessage>[]
        : (ref.watch(vulkanMessagesProvider(chat.conversationId!)).value ?? const <VulkanMessage>[]);
    final profile = ref.watch(profileProvider).value;
    final t = Theme.of(context).textTheme;
    final desktop = Responsive.isDesktop(context);

    ref.listen(vulkanChatProvider.select((s) => s.streamingText.length), (_, _) => _scrollToEnd());

    final empty = messages.isEmpty && !chat.streaming;

    return Column(
      children: [
        // Cabeçalho do Vulkan
        Padding(
          padding: EdgeInsets.fromLTRB(desktop ? 28 : 16, desktop ? 20 : 8, 12, 8),
          child: Row(
            children: [
              VulkanAvatar(size: 46, thinking: chat.streaming),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('VULKAN', style: t.headlineSmall?.copyWith(letterSpacing: 3, fontWeight: FontWeight.w800)),
                    Text(
                      chat.streaming ? 'Digitando…' : 'Seu treinador de obsidiana',
                      style: t.bodySmall?.copyWith(color: chat.streaming ? AppColors.ember : null),
                    ),
                  ],
                ),
              ),
              if (!desktop) ...[
                IconButton(
                  tooltip: 'Conversas',
                  icon: const Icon(Icons.history),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    builder: (ctx) => SizedBox(height: 480, child: _ConversationList(onSelected: () => Navigator.pop(ctx))),
                  ),
                ),
                IconButton(
                  tooltip: 'Nova conversa',
                  icon: const Icon(Icons.add_comment_outlined),
                  onPressed: () => ref.read(vulkanChatProvider.notifier).newConversation(),
                ),
              ],
              _ContextToggle(allowed: profile?.aiContextAllowed ?? true),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: empty
              ? _Welcome(onSuggestion: _send, name: profile?.name ?? '')
              : ListView(
                  controller: _scroll,
                  padding: EdgeInsets.symmetric(horizontal: desktop ? 28 : 14, vertical: 16),
                  children: [
                    for (final m in messages) _Bubble(role: m.role, content: m.content),
                    if (chat.streaming)
                      chat.streamingText.isEmpty
                          ? const _ThinkingBubble()
                          : _Bubble(role: 'assistant', content: chat.streamingText, streaming: true),
                    if (chat.error != null) _ErrorBubble(message: chat.error!, onClose: () => ref.read(vulkanChatProvider.notifier).clearError()),
                  ],
                ),
        ),
        if (!empty && !chat.streaming)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: desktop ? 28 : 14),
              children: [
                for (final s in kVulkanSuggestions.take(4))
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(label: Text(s), onPressed: () => _send(s)),
                  ),
              ],
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(desktop ? 28 : 12, 8, desktop ? 28 : 12, desktop ? 20 : 12),
          child: CallbackShortcuts(
            bindings: {const SingleActivator(LogicalKeyboardKey.enter): _send},
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Fale com o Vulkan…',
                      prefixIcon: const Icon(Icons.local_fire_department_outlined, color: AppColors.ember),
                      helperText: desktop ? 'Enter envia · Shift+Enter quebra linha' : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: EdgeInsets.only(bottom: desktop ? 22 : 2),
                  child: chat.streaming
                      ? IconButton.filledTonal(
                          tooltip: 'Parar',
                          onPressed: () => ref.read(vulkanChatProvider.notifier).stop(),
                          icon: const Icon(Icons.stop_rounded),
                        )
                      : IconButton.filled(
                          tooltip: 'Enviar',
                          style: IconButton.styleFrom(backgroundColor: AppColors.lava, foregroundColor: const Color(0xFF1A0A02), minimumSize: const Size(52, 52)),
                          onPressed: _send,
                          icon: const Icon(Icons.arrow_upward_rounded),
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ContextToggle extends ConsumerWidget {
  const _ContextToggle({required this.allowed});
  final bool allowed;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Tooltip(
        message: allowed
            ? 'O Vulkan lê seu histórico, PRs, medidas e objetivo para personalizar as respostas. Toque para desativar.'
            : 'O Vulkan não está lendo seus dados. Toque para permitir.',
        child: IconButton(
          icon: Icon(allowed ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: allowed ? AppColors.ember : AppColors.textMuted),
          onPressed: () async {
            await ref.read(profileRepositoryProvider).update(ProfilesCompanion(aiContextAllowed: Value(!allowed)));
            if (context.mounted) {
              showSnack(context, !allowed ? 'Vulkan agora lê seus dados de treino.' : 'Vulkan não vai mais ler seus dados.');
            }
          },
        ),
      );
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onSuggestion, required this.name});
  final ValueChanged<String> onSuggestion;
  final String name;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            children: [
              const SizedBox(height: 12),
              const VulkanAvatar(size: 170),
              const SizedBox(height: 22),
              Text(name.isEmpty ? 'E aí! Eu sou o Vulkan.' : 'E aí, $name! Eu sou o Vulkan.', style: t.headlineMedium, textAlign: TextAlign.center),
              const SizedBox(height: 10),
              Text(
                'Nasci do fogo de um vulcão e virei obsidiana. Hoje sou o seu treinador: '
                'monto sua ficha, acompanho sua evolução e tiro suas dúvidas de treino e alimentação.',
                style: t.bodyLarge?.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  for (final s in kVulkanSuggestions)
                    ActionChip(
                      avatar: const Icon(Icons.bolt, size: 16, color: AppColors.ember),
                      label: Text(s),
                      onPressed: () => onSuggestion(s),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'O Vulkan não substitui médico, fisioterapeuta ou nutricionista. Em caso de dor ou lesão, procure um profissional.',
                style: t.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bubble extends ConsumerWidget {
  const _Bubble({required this.role, required this.content, this.streaming = false});
  final String role;
  final String content;
  final bool streaming;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = role == 'user';
    final t = Theme.of(context).textTheme;
    final plan = user || streaming ? null : RoutinePlan.tryParseFromMessage(content);
    var display = user ? content : RoutinePlan.stripBlock(content);
    if (streaming && RoutinePlan.hasOpenBlock(content)) {
      display = content.substring(0, content.indexOf('```ficha')).trim();
    }
    final maxWidth = Responsive.isDesktop(context) ? 680.0 : MediaQuery.sizeOf(context).width * 0.86;

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: user ? AppColors.obsidian3 : AppColors.obsidian1,
        gradient: user ? null : AppColors.obsidianSurface,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(user ? 18 : 4),
          bottomRight: Radius.circular(user ? 4 : 18),
        ),
        border: Border.all(color: user ? Colors.transparent : const Color(0xFF2E2A38)),
      ),
      child: user
          ? SelectableText(content, style: t.bodyLarge)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarkdownBody(
                  data: display.isEmpty ? '…' : display,
                  selectable: !streaming,
                  styleSheet: MarkdownStyleSheet(
                    p: t.bodyLarge,
                    a: t.bodyLarge?.copyWith(color: AppColors.ember, decoration: TextDecoration.underline),
                    em: t.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
                    h4: t.titleSmall,
                    h5: t.titleSmall,
                    h6: t.titleSmall,
                    blockquote: t.bodyLarge,
                    tableBody: t.bodyMedium,
                    tableHead: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                    blockSpacing: 10,
                    listIndent: 22,
                    blockquotePadding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                    codeblockPadding: const EdgeInsets.all(10),
                    codeblockDecoration: BoxDecoration(color: AppColors.obsidian3, borderRadius: BorderRadius.circular(8)),
                    horizontalRuleDecoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.obsidian4))),
                    strong: t.bodyLarge?.copyWith(fontWeight: FontWeight.w700, color: AppColors.ember),
                    h1: t.titleLarge,
                    h2: t.titleLarge,
                    h3: t.titleMedium,
                    listBullet: t.bodyLarge?.copyWith(color: AppColors.lava),
                    code: t.bodyMedium?.copyWith(fontFamily: 'monospace', backgroundColor: AppColors.obsidian3),
                    blockquoteDecoration: BoxDecoration(
                      color: AppColors.obsidian2,
                      border: const Border(left: BorderSide(color: AppColors.lava, width: 3)),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                if (streaming && RoutinePlan.hasOpenBlock(content)) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                      const SizedBox(width: 8),
                      Text('Montando a ficha…', style: t.bodySmall),
                    ],
                  ),
                ],
                if (plan != null) ...[const SizedBox(height: 14), _PlanCard(plan: plan)],
              ],
            ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment: user ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!user) ...[VulkanAvatar(size: 30, thinking: streaming), const SizedBox(width: 10)],
          Flexible(child: bubble),
        ],
      ),
    );
  }
}

class _PlanCard extends ConsumerStatefulWidget {
  const _PlanCard({required this.plan});
  final RoutinePlan plan;

  @override
  ConsumerState<_PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends ConsumerState<_PlanCard> {
  bool _saving = false;
  String? _savedId;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = widget.plan;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.obsidian0,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.lava.withValues(alpha: 0.5)),
        boxShadow: [BoxShadow(color: AppColors.lava.withValues(alpha: 0.15), blurRadius: 18)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.assignment_outlined, color: AppColors.ember, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(p.name, style: t.titleMedium)),
            ],
          ),
          if (p.description.isNotEmpty) Text(p.description, style: t.bodySmall),
          const SizedBox(height: 10),
          for (final w in p.workouts)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: '${w.name}\n', style: t.titleSmall),
                  TextSpan(text: w.exercises.map((e) => '${e.name} ${e.sets}×${e.reps}').join(' · '), style: t.bodySmall),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          if (_savedId == null)
            LavaButton(
              label: 'Salvar ficha',
              icon: Icons.save_alt,
              compact: true,
              loading: _saving,
              onPressed: () async {
                setState(() => _saving = true);
                try {
                  final id = await ref.read(routineRepositoryProvider).savePlan(p);
                  if (!mounted || !context.mounted) return;
                  setState(() => _savedId = id);
                  showSnack(context, 'Ficha "${p.name}" salva nos seus treinos.');
                } catch (_) {
                  if (context.mounted) showSnack(context, 'Não foi possível salvar a ficha.', error: true);
                } finally {
                  if (mounted) setState(() => _saving = false);
                }
              },
            )
          else
            OutlinedButton.icon(
              onPressed: () => context.go(Routes.routine(_savedId!)),
              icon: const Icon(Icons.check, color: AppColors.success),
              label: const Text('Salva · abrir ficha'),
            ),
        ],
      ),
    );
  }
}

class _ThinkingBubble extends StatelessWidget {
  const _ThinkingBubble();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          children: [
            const VulkanAvatar(size: 30, thinking: true),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(gradient: AppColors.obsidianSurface, borderRadius: BorderRadius.circular(18)),
              child: const _LavaDots(),
            ),
          ],
        ),
      );
}

class _LavaDots extends StatefulWidget {
  const _LavaDots();

  @override
  State<_LavaDots> createState() => _LavaDotsState();
}

class _LavaDotsState extends State<_LavaDots> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++) ...[
              Builder(builder: (_) {
                final v = ((_c.value * 3 - i) % 3) / 3;
                final s = 1 - (v - 0.5).abs() * 2;
                return Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color.lerp(AppColors.magma, AppColors.ember, s),
                    boxShadow: [BoxShadow(color: AppColors.lava.withValues(alpha: 0.6 * s), blurRadius: 8)],
                  ),
                );
              }),
              if (i < 2) const SizedBox(width: 6),
            ],
          ],
        ),
      );
}

class _ErrorBubble extends StatelessWidget {
  const _ErrorBubble({required this.message, required this.onClose});
  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: AppColors.danger),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
            IconButton(icon: const Icon(Icons.close, size: 18), onPressed: onClose),
          ],
        ),
      );
}
