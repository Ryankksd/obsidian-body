import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obsidian_logo.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../data/auth_failure.dart';
import 'auth_controller.dart';
import 'auth_scaffold.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _remember = true;
  bool _obscure = true;
  bool _loadingEmail = false;
  bool _loadingGoogle = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final msg = ref.read(authControllerProvider).message;
      if (msg != null && msg.isNotEmpty && mounted) {
        setState(() => _error = msg);
        ref.read(authControllerProvider.notifier).clearMessage();
      }
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, {required bool google}) async {
    setState(() {
      _error = null;
      google ? _loadingGoogle = true : _loadingEmail = true;
    });
    try {
      await ref.read(authRepositoryProvider).setRememberMe(_remember);
      await action();
    } on AuthCancelled {
      // silêncio: o usuário desistiu
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) {
        setState(() {
          _loadingGoogle = false;
          _loadingEmail = false;
        });
      }
    }
  }

  Future<void> _emailLogin() async {
    if (!_form.currentState!.validate()) return;
    await _run(
      () => ref.read(authRepositoryProvider).signInWithEmail(email: _email.text, password: _password.text),
      google: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final desktop = Responsive.isDesktop(context);
    final busy = _loadingEmail || _loadingGoogle;

    return AuthScaffold(
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!desktop) ...[
                const Center(child: ObsidianLogo(size: 96)),
                const SizedBox(height: 20),
                const ObsidianWordmark(),
                const SizedBox(height: 36),
              ] else ...[
                Text('Entrar', style: t.displaySmall),
                const SizedBox(height: 6),
                Text('Forje seu corpo.', style: t.bodyLarge?.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 32),
              ],
              _GoogleButton(loading: _loadingGoogle, onPressed: busy ? null : () => _run(
                    () => ref.read(authRepositoryProvider).signInWithGoogle(),
                    google: true,
                  )),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text('ou com e-mail', style: t.bodySmall),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'E-mail', prefixIcon: Icon(Icons.mail_outline)),
                validator: (v) => (v == null || !v.contains('@') || !v.contains('.')) ? 'Informe um e-mail válido' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _emailLogin(),
                decoration: InputDecoration(
                  labelText: 'Senha',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Mostrar senha' : 'Ocultar senha',
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) => (v == null || v.isEmpty) ? 'Informe sua senha' : null,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Checkbox(
                    key: const Key('remember_me'),
                    value: _remember,
                    onChanged: (v) => setState(() => _remember = v ?? true),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _remember = !_remember),
                      child: Text('Manter conectado', style: t.bodyMedium),
                    ),
                  ),
                  Flexible(
                    child: TextButton(
                      onPressed: () => context.push(Routes.forgot),
                      child: const Text('Esqueci minha senha', overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                AuthBanner(_error!),
              ],
              const SizedBox(height: 18),
              LavaButton(label: 'Entrar', icon: Icons.login, loading: _loadingEmail, onPressed: busy ? null : _emailLogin),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Não tem conta?', style: t.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                  TextButton(onPressed: () => context.push(Routes.signup), child: const Text('Criar conta')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed, required this.loading});
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.obsidian2,
          side: const BorderSide(color: AppColors.obsidian4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading)
              const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.2))
            else
              const _GoogleG(),
            const SizedBox(width: 12),
            const Text('Entrar com Google'),
          ],
        ),
      );
}

/// "G" do Google desenhado (sem depender de imagem).
class _GoogleG extends StatelessWidget {
  const _GoogleG();

  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: 20, child: CustomPaint(painter: _GPainter()));
}

class _GPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Rect.fromLTWH(s * 0.1, s * 0.1, s * 0.8, s * 0.8);
    final stroke = s * 0.18;
    Paint p(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    const deg = 3.14159265 / 180;
    canvas.drawArc(rect, -40 * deg, -100 * deg, false, p(const Color(0xFFEA4335)));
    canvas.drawArc(rect, -140 * deg, -90 * deg, false, p(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, -230 * deg, -95 * deg, false, p(const Color(0xFF34A853)));
    canvas.drawArc(rect, 35 * deg, -75 * deg, false, p(const Color(0xFF4285F4)));
    canvas.drawLine(Offset(s * 0.5, s * 0.5), Offset(s * 0.92, s * 0.5), p(const Color(0xFF4285F4)));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
