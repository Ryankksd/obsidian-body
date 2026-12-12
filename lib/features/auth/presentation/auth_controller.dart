import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../data/sync/sync_service.dart';
import '../../settings/data/app_settings.dart';
import '../../settings/data/profile_repository.dart';
import '../data/auth_repository.dart';
import '../domain/session_policy.dart';

enum AuthStatus { unknown, authenticated, unauthenticated, locked, passwordRecovery }

class AuthViewState {
  const AuthViewState(this.status, {this.user, this.message});
  final AuthStatus status;
  final AppUser? user;
  final String? message;

  bool get isDemo => user?.isDemo ?? false;
}

class AuthController extends Notifier<AuthViewState> {
  StreamSubscription<AuthEvent>? _sub;
  bool _expectRecovery = false;

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  AuthViewState build() {
    final repo = ref.watch(authRepositoryProvider);
    _sub?.cancel();
    _sub = repo.events.listen(_onEvent);
    ref.onDispose(() => _sub?.cancel());

    final settings = ref.read(appSettingsProvider);
    final destination = SessionPolicy.decide(SessionSnapshot(
      isDemo: repo.isDemo,
      hasSession: repo.hasSession,
      biometricLockEnabled: settings.biometricLock,
    ));
    final user = repo.currentUser;
    if (user != null && destination != StartupDestination.login) _afterLogin(user);
    return switch (destination) {
      StartupDestination.home => AuthViewState(AuthStatus.authenticated, user: user),
      StartupDestination.lock => AuthViewState(AuthStatus.locked, user: user),
      StartupDestination.login => const AuthViewState(AuthStatus.unauthenticated),
    };
  }

  void _onEvent(AuthEvent event) {
    switch (event) {
      case SignedIn(:final user):
        if (_expectRecovery) {
          _expectRecovery = false;
          state = AuthViewState(AuthStatus.passwordRecovery, user: user);
          return;
        }
        if (state.status == AuthStatus.passwordRecovery) return;
        if (state.status != AuthStatus.authenticated && state.status != AuthStatus.locked) {
          state = AuthViewState(AuthStatus.authenticated, user: user);
          _afterLogin(user);
        }
      case SignedOut(:final reason):
        state = AuthViewState(AuthStatus.unauthenticated, message: SessionPolicy.messageFor(reason));
      case PasswordRecovery():
        state = AuthViewState(AuthStatus.passwordRecovery, user: _repo.currentUser);
    }
  }

  void _afterLogin(AppUser user) {
    Future.microtask(() async {
      await ref.read(profileRepositoryProvider).ensure(name: user.name);
      final sync = ref.read(syncServiceProvider);
      if (sync != null) {
        await sync.ensureOwner();
        await ref.read(syncControllerProvider.notifier).syncNow();
      }
    });
  }

  void unlock() => state = AuthViewState(AuthStatus.authenticated, user: _repo.currentUser);

  void recoveryDone() => state = AuthViewState(AuthStatus.authenticated, user: _repo.currentUser);

  /// Chamado antes de validar o código de recuperação: o login resultante
  /// deve levar à tela de nova senha, não ao início.
  void expectRecovery(bool value) => _expectRecovery = value;

  void clearMessage() {
    if (state.message != null) state = AuthViewState(state.status, user: state.user);
  }

  Future<void> signOut({bool allDevices = false}) async {
    await ref.read(syncControllerProvider.notifier).syncNow();
    await _repo.signOut(allDevices: allDevices);
    state = const AuthViewState(AuthStatus.unauthenticated);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthViewState>(AuthController.new);

final currentUserProvider = Provider<AppUser?>((ref) => ref.watch(authControllerProvider).user);
