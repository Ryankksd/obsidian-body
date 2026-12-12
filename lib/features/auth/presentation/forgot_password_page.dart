import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../data/auth_failure.dart';
import 'auth_controller.dart';
import 'auth_scaffold.dart';

/// "Esqueci minha senha": envia e-mail com link (Android abre o app pelo deep
/// link) e com código de 6 dígitos (funciona em qualquer plataforma).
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
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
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
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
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
      ref.read(authControllerProvider.notifier).expectRecovery(true);
      await ref.read(authRepositoryProvider).verifyRecoveryCode(email: _email.text, code: _code.text);
    } on AuthFailure catch (e) {
      ref.read(authControllerProvider.notifier).expectRecovery(false);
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
            _sent
                ? 'Enviamos um e-mail para ${_email.text.trim()}. Abra o link no celular ou digite o código de 6 dígitos abaixo.'
                : 'Informe o e-mail da sua conta. Vamos enviar um link e um código para criar uma nova senha.',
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
