import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../data/auth_failure.dart';
import 'auth_scaffold.dart';

class SignUpPage extends ConsumerStatefulWidget {
  const SignUpPage({super.key});

  @override
  ConsumerState<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends ConsumerState<SignUpPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;
  String? _pendingEmail;
  bool _resent = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.setRememberMe(true);
      final needsConfirmation = await repo.signUp(name: _name.text, email: _email.text, password: _password.text);
      if (needsConfirmation && mounted) setState(() => _pendingEmail = _email.text.trim());
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    try {
      await ref.read(authRepositoryProvider).resendConfirmation(_pendingEmail!);
      if (mounted) setState(() => _resent = true);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (_pendingEmail != null) {
      return AuthScaffold(
        showBack: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.mark_email_unread_outlined, size: 64, color: AppColors.ember),
            const SizedBox(height: 20),
            Text('Verifique seu e-mail', style: t.headlineMedium, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Text(
              'Enviamos um link de confirmação para $_pendingEmail. Abra o link para ativar sua conta e depois entre no app.',
              style: t.bodyMedium?.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (_resent) const AuthBanner('E-mail reenviado. Confira também a caixa de spam.', success: true),
            if (_error != null) AuthBanner(_error!),
            const SizedBox(height: 16),
            LavaButton(label: 'Já confirmei, entrar', icon: Icons.login, onPressed: () => context.pop()),
            const SizedBox(height: 10),
            TextButton(onPressed: _resend, child: const Text('Reenviar e-mail')),
          ],
        ),
      );
    }

    return AuthScaffold(
      showBack: true,
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Criar conta', style: t.displaySmall),
              const SizedBox(height: 6),
              Text('A rocha bruta começa aqui.', style: t.bodyLarge?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 28),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(labelText: 'Como quer ser chamado?', prefixIcon: Icon(Icons.person_outline)),
                validator: (v) => (v == null || v.trim().length < 2) ? 'Informe seu nome' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(labelText: 'E-mail', prefixIcon: Icon(Icons.mail_outline)),
                validator: (v) => (v == null || !v.contains('@') || !v.contains('.')) ? 'Informe um e-mail válido' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: 'Senha',
                  helperText: 'Mínimo de 8 caracteres, com letras e números',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: validatePassword,
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_error != null) ...[const SizedBox(height: 14), AuthBanner(_error!)],
              const SizedBox(height: 24),
              LavaButton(label: 'Criar conta', icon: Icons.local_fire_department, loading: _loading, onPressed: _submit),
              const SizedBox(height: 14),
              Text(
                'Ao criar a conta, você concorda em armazenarmos seus dados de treino para sincronização. '
                'Você pode exportá-los ou excluir a conta a qualquer momento (LGPD).',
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
