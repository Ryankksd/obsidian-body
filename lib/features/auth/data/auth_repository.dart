import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../domain/session_policy.dart';
import 'auth_failure.dart';
import 'google_auth.dart';
import 'loopback_callback.dart';
import 'secure_session_storage.dart';

class AppUser {
  const AppUser({required this.id, required this.email, required this.name, this.isDemo = false});

  final String id;
  final String email;
  final String name;
  final bool isDemo;

  static const demo = AppUser(id: 'demo', email: 'demo@obsidianbody.app', name: 'Atleta', isDemo: true);
}

/// Eventos relevantes para a navegação.
sealed class AuthEvent {
  const AuthEvent();
}

class SignedIn extends AuthEvent {
  const SignedIn(this.user);
  final AppUser user;
}

class SignedOut extends AuthEvent {
  const SignedOut(this.reason);
  final LogoutReason reason;
}

class PasswordRecovery extends AuthEvent {
  const PasswordRecovery();
}

abstract interface class AuthRepository {
  bool get isDemo;
  AppUser? get currentUser;
  bool get hasSession;
  bool get rememberMe;
  String? get accessToken;
  Stream<AuthEvent> get events;

  Future<void> setRememberMe(bool value);
  Future<void> signInWithGoogle();
  Future<void> signInWithEmail({required String email, required String password});

  /// Retorna true se a conta precisa de confirmação por e-mail.
  Future<bool> signUp({required String name, required String email, required String password});
  Future<void> resendConfirmation(String email);
  Future<void> sendPasswordReset(String email);
  Future<void> verifyRecoveryCode({required String email, required String code});

  /// Desktop: espera o usuário abrir o link de recuperação neste computador
  /// (retorno pelo servidor loopback). Completa quando a sessão de
  /// recuperação é criada ou com [AuthFailure]. No Android não faz nada (o
  /// deep link cuida disso).
  Future<void> waitForRecoveryLink();

  /// Interrompe [waitForRecoveryLink].
  Future<void> cancelRecoveryLink();
  Future<void> updatePassword(String newPassword);
  Future<void> updateName(String name);
  Future<void> signOut({bool allDevices = false});
  Future<void> deleteAccount();
}

/// Implementação real com Supabase.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client, this._storage) : _google = GoogleAuth(_client) {
    _sub = _client.auth.onAuthStateChange.listen(_onAuthChange, onError: _onAuthError);
  }

  final SupabaseClient _client;
  final SecureSessionStorage _storage;
  final GoogleAuth _google;
  final _events = StreamController<AuthEvent>.broadcast();
  StreamSubscription<AuthState>? _sub;
  bool _userInitiatedSignOut = false;
  LogoutReason _pendingReason = LogoutReason.expired;

  @override
  bool get isDemo => false;

  @override
  bool get hasSession => _client.auth.currentSession != null;

  @override
  bool get rememberMe => _storage.rememberMe;

  @override
  String? get accessToken => _client.auth.currentSession?.accessToken;

  @override
  AppUser? get currentUser => _map(_client.auth.currentUser);

  @override
  Stream<AuthEvent> get events => _events.stream;

  AppUser? _map(User? u) {
    if (u == null) return null;
    final meta = u.userMetadata ?? const {};
    final name = (meta['full_name'] ?? meta['name'] ?? (u.email ?? '').split('@').first).toString();
    return AppUser(id: u.id, email: u.email ?? '', name: name);
  }

  void _onAuthChange(AuthState state) {
    switch (state.event) {
      case AuthChangeEvent.signedIn:
      case AuthChangeEvent.initialSession when state.session != null:
        final user = _map(state.session?.user);
        if (user != null) _events.add(SignedIn(user));
      case AuthChangeEvent.passwordRecovery:
        _events.add(const PasswordRecovery());
      case AuthChangeEvent.signedOut:
        final reason = _userInitiatedSignOut ? LogoutReason.userRequested : _pendingReason;
        _userInitiatedSignOut = false;
        _pendingReason = LogoutReason.expired;
        _events.add(SignedOut(reason));
      default:
        break;
    }
  }

  void _onAuthError(Object error) {
    // Refresh recusado pelo servidor → a biblioteca encerra a sessão; aqui
    // classificamos o motivo para a mensagem amigável.
    if (error is AuthException &&
        SessionPolicy.isPermanentRefreshFailure(
          statusCode: int.tryParse(error.statusCode ?? ''),
          errorCode: error.code,
          message: error.message,
        )) {
      _pendingReason = error.code == 'refresh_token_already_used' || error.code == 'session_not_found'
          ? LogoutReason.revoked
          : LogoutReason.expired;
      if (_client.auth.currentSession == null) {
        _events.add(SignedOut(_pendingReason));
      }
    }
  }

  @override
  Future<void> setRememberMe(bool value) => _storage.setRememberMe(value);

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthCancelled {
      rethrow;
    } catch (e) {
      throw AuthFailure.from(e);
    }
  }

  @override
  Future<void> signInWithGoogle() => _guard(_google.signIn);

  @override
  Future<void> signInWithEmail({required String email, required String password}) =>
      _guard(() => _client.auth.signInWithPassword(email: email.trim(), password: password));

  @override
  Future<bool> signUp({required String name, required String email, required String password}) => _guard(() async {
        final res = await _client.auth.signUp(
          email: email.trim(),
          password: password,
          emailRedirectTo: Env.authRedirectUrl,
          data: {'full_name': name.trim()},
        );
        return res.session == null;
      });

  @override
  Future<void> resendConfirmation(String email) => _guard(
        () => _client.auth.resend(type: OtpType.signup, email: email.trim(), emailRedirectTo: Env.authRedirectUrl),
      );

  @override
  Future<void> sendPasswordReset(String email) => _guard(() => _client.auth.resetPasswordForEmail(
        email.trim(),
        // No Windows o link volta para o app pelo loopback; no Android, pelo deep link.
        redirectTo: LoopbackCallback.isDesktop ? LoopbackCallback.redirectUrl : Env.authRedirectUrl,
      ));

  LoopbackCallback? _recoveryLoopback;

  @override
  Future<void> waitForRecoveryLink() async {
    if (!LoopbackCallback.isDesktop || _recoveryLoopback != null) return;
    final loopback = _recoveryLoopback = await LoopbackCallback.open();
    try {
      final params = await loopback.waitForCallback(
        timeout: const Duration(minutes: 30),
        timeoutMessage: 'O link expirou. Peça um novo e-mail de recuperação.',
        successMessage: 'Tudo certo! Volte ao app para criar sua nova senha.',
        failureMessage: 'Link inválido ou expirado. Volte ao app e peça um novo e-mail.',
      );
      final code = params['code'];
      if (code == null) {
        throw AuthFailure(params['error_description'] ?? 'Link inválido ou expirado. Peça um novo e-mail.');
      }
      await _guard(() => _client.auth.exchangeCodeForSession(code));
    } on StateError {
      // Servidor fechado por cancelRecoveryLink() antes do retorno.
    } finally {
      _recoveryLoopback = null;
      await loopback.close();
    }
  }

  @override
  Future<void> cancelRecoveryLink() async {
    final loopback = _recoveryLoopback;
    _recoveryLoopback = null;
    await loopback?.close();
  }

  @override
  Future<void> verifyRecoveryCode({required String email, required String code}) =>
      _guard(() => _client.auth.verifyOTP(type: OtpType.recovery, email: email.trim(), token: code.trim()));

  @override
  Future<void> updatePassword(String newPassword) =>
      _guard(() => _client.auth.updateUser(UserAttributes(password: newPassword)));

  @override
  Future<void> updateName(String name) =>
      _guard(() => _client.auth.updateUser(UserAttributes(data: {'full_name': name.trim()})));

  @override
  Future<void> signOut({bool allDevices = false}) async {
    _userInitiatedSignOut = true;
    await _google.signOut();
    try {
      await _client.auth.signOut(scope: allDevices ? SignOutScope.global : SignOutScope.local);
    } catch (_) {
      // Offline: a sessão local é removida mesmo assim.
      await _storage.removePersistedSession();
    }
  }

  @override
  Future<void> deleteAccount() => _guard(() async {
        final res = await _client.functions.invoke('delete-account', method: HttpMethod.post);
        if (res.status != 200) throw const AuthFailure('Não foi possível excluir a conta.');
        _pendingReason = LogoutReason.accountDeleted;
        _userInitiatedSignOut = false;
        await _client.auth.signOut(scope: SignOutScope.local).catchError((_) {});
        await _storage.removePersistedSession();
      });

  void dispose() {
    _sub?.cancel();
    _events.close();
  }
}

/// Modo Demonstração: sem rede, usuário fictício, nada é enviado.
class DemoAuthRepository implements AuthRepository {
  final _events = StreamController<AuthEvent>.broadcast();
  AppUser _user = AppUser.demo;

  @override
  bool get isDemo => true;
  @override
  AppUser? get currentUser => _user;
  @override
  bool get hasSession => true;
  @override
  bool get rememberMe => true;
  @override
  String? get accessToken => null;
  @override
  Stream<AuthEvent> get events => _events.stream;

  Never _unavailable() =>
      throw const AuthFailure('Indisponível no Modo Demonstração. Configure o Supabase (docs/SETUP.md).');

  @override
  Future<void> setRememberMe(bool value) async {}
  @override
  Future<void> signInWithGoogle() async => _unavailable();
  @override
  Future<void> signInWithEmail({required String email, required String password}) async => _unavailable();
  @override
  Future<bool> signUp({required String name, required String email, required String password}) async =>
      _unavailable();
  @override
  Future<void> resendConfirmation(String email) async => _unavailable();
  @override
  Future<void> sendPasswordReset(String email) async => _unavailable();
  @override
  Future<void> verifyRecoveryCode({required String email, required String code}) async => _unavailable();
  @override
  Future<void> waitForRecoveryLink() async => _unavailable();
  @override
  Future<void> cancelRecoveryLink() async {}
  @override
  Future<void> updatePassword(String newPassword) async => _unavailable();
  @override
  Future<void> updateName(String name) async {
    _user = AppUser(id: _user.id, email: _user.email, name: name, isDemo: true);
  }

  @override
  Future<void> signOut({bool allDevices = false}) async {}
  @override
  Future<void> deleteAccount() async {}
}
