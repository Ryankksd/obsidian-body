import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../data/auth_failure.dart';
import '../data/loopback_callback.dart';
import 'auth_controller.dart';
import 'auth_scaffold.dart';

/// "Esqueci minha senha": envia e-mail com link de recuperação.
/// - Android: o link abre o app pelo deep link.
/// - Windows: o link volta para o app pelo servidor loopback (o app fica
///   esperando enquanto esta tela está aberta).
/// - Código de 6 dígitos: alternativa quando o modelo de e-mail inclui
///   `{{ .Token }}` (requer SMTP próprio no plano gratuito do Supabase).
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _sent = false;
  bool _loading = false;
  bool _waitingLink = false;
  String? _error;
  late final _auth = ref.read(authRepositoryProvider);
  late final _controller = ref.read(authControllerProvider.notifier);

  @override
  void dispose() {
    if (_waitingLink) {
      _auth.cancelRecoveryLink();
      _controller.expectRecovery(false);
    }
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  /// Windows: fica esperando o usuário abrir o link do e-mail neste PC.
  Future<void> _waitForLink() async {
    if (!LoopbackCallback.isDesktop || _waitingLink) return;
    setState(() => _waitingLink = true);
    _controller.expectRecovery(true);
    try {
      await _auth.waitForRecoveryLink();
    } on AuthFailure catch (e) {
      _controller.expectRecovery(false);
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _waitingLink = false);
    }
  }

  Future<void> _send() async {
    if (!_email.text.contains('@')) {
      setState(() => _error = 'Informe um e-mail válido');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _auth.sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
      unawaited(_waitForLink());
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verify() async {
    if (_code.text.trim().length < 6) {
      setState(() => _error = 'Digite o código de 6 dígitos do e-mail');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _controller.expectRecovery(true);
      await _auth.verifyRecoveryCode(email: _email.text, code: _code.text);
    } on AuthFailure catch (e) {
      if (!_waitingLink) _controller.expectRecovery(false);
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AuthScaffold(
      showBack: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Recuperar senha', style: t.displaySmall),
          const SizedBox(height: 8),
          Text(
            !_sent
                ? 'Informe o e-mail da sua conta. Vamos enviar um link para você criar uma nova senha.'
                : LoopbackCallback.isDesktop
                    ? 'Enviamos um e-mail para ${_email.text.trim()}. Abra o link NESTE computador e deixe esta tela aberta: '
                        'o app continua sozinho. Se o e-mail trouxer um código, você também pode digitá-lo abaixo.'
                    : 'Enviamos um e-mail para ${_email.text.trim()}. Toque no link pelo celular para voltar ao app, '
                        'ou digite o código do e-mail abaixo, se houver.',
            style: t.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 28),
          TextField(
            controller: _email,
            enabled: !_sent,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'E-mail', prefixIcon: Icon(Icons.mail_outline)),
          ),
          if (_sent) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              maxLength: 8,
              decoration: const InputDecoration(labelText: 'Código do e-mail', prefixIcon: Icon(Icons.pin_outlined)),
            ),
          ],
          if (_waitingLink) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 10),
                Expanded(child: Text('Esperando você abrir o link do e-mail…', style: t.bodySmall)),
              ],
            ),
          ],
          if (_error != null) ...[const SizedBox(height: 14), AuthBanner(_error!)],
          const SizedBox(height: 20),
          LavaButton(
            label: _sent ? 'Validar código' : 'Enviar e-mail',
            icon: _sent ? Icons.verified_outlined : Icons.send_outlined,
            loading: _loading,
            onPressed: _sent ? _verify : _send,
          ),
          if (_sent) TextButton(onPressed: _loading ? null : _send, child: const Text('Reenviar e-mail')),
        ],
      ),
    );
  }
}
