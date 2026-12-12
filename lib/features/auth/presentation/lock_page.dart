import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/services/biometric_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/obsidian_logo.dart';
import '../../../core/widgets/obsidian_widgets.dart';
import 'auth_controller.dart';

final biometricServiceProvider = Provider<BiometricService>((ref) => BiometricService());

/// Bloqueio ao abrir o app (biometria no Android, Windows Hello no PC).
class LockPage extends ConsumerStatefulWidget {
  const LockPage({super.key});

  @override
  ConsumerState<LockPage> createState() => _LockPageState();
}

class _LockPageState extends ConsumerState<LockPage> {
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok = await ref.read(biometricServiceProvider).authenticate();
    if (!mounted) return;
    if (ok) {
      ref.read(authControllerProvider.notifier).unlock();
    } else {
      setState(() => _failed = true);
    }
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      backgroundColor: AppColors.obsidian0,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ObsidianLogo(size: 104),
                const SizedBox(height: 28),
                Text('Olá${user == null ? '' : ', ${user.name}'}', style: t.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  _failed ? 'Não foi possível confirmar. Tente novamente.' : 'Desbloqueie para entrar na forja.',
                  style: t.bodyMedium?.copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                LavaButton(label: 'Desbloquear', icon: Icons.fingerprint, loading: _busy, onPressed: _unlock),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => ref.read(authControllerProvider.notifier).signOut(),
                  child: const Text('Entrar com outra conta'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
