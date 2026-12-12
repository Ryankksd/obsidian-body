import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../data/auth_failure.dart';
import 'auth_controller.dart';
import 'auth_scaffold.dart';

/// Definição da nova senha após o link/código de recuperação.
class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).updatePassword(_password.text);
      if (!mounted) return;
      showSnack(context, 'Senha atualizada. Bem-vindo de volta à forja.');
      ref.read(authControllerProvider.notifier).recoveryDone();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AuthScaffold(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Nova senha', style: t.displaySmall),
            const SizedBox(height: 8),
            Text('Escolha uma senha forte.', style: t.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 28),
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Nova senha', prefixIcon: Icon(Icons.lock_outline)),
              validator: validatePassword,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirm,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirmar senha', prefixIcon: Icon(Icons.lock_reset)),
              validator: (v) => v != _password.text ? 'As senhas não coincidem' : null,
            ),
            if (_error != null) ...[const SizedBox(height: 14), AuthBanner(_error!)],
            const SizedBox(height: 24),
            LavaButton(label: 'Salvar nova senha', loading: _loading, onPressed: _save),
            TextButton(
              onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }
}
