/// Regras puras de sessão persistente ("Manter conectado").
/// Isoladas aqui para serem testadas sem Supabase nem plugins.
library;

/// Para onde o app vai ao abrir.
enum StartupDestination { home, login, lock }

/// Motivo de volta ao login (mostrado com mensagem amigável).
enum LogoutReason { none, userRequested, expired, revoked, accountDeleted }

class SessionSnapshot {
  const SessionSnapshot({
    required this.isDemo,
    required this.hasSession,
    required this.biometricLockEnabled,
    this.refreshTokenRejected = false,
  });

  /// App sem chaves do Supabase → Modo Demonstração.
  final bool isDemo;

  /// Existe uma sessão recuperada (do armazenamento seguro ou da memória).
  final bool hasSession;

  /// Usuário ativou "Desbloquear com biometria/PIN".
  final bool biometricLockEnabled;

  /// O servidor recusou o refresh token (expirado de vez ou revogado).
  final bool refreshTokenRejected;
}

abstract final class SessionPolicy {
  /// Decide o destino inicial do app (tela de splash).
  ///
  /// - Demo: sempre entra (com bloqueio biométrico se ativado).
  /// - Sessão válida: entra direto (ou bloqueio biométrico).
  /// - Sem sessão ou refresh recusado: login.
  ///
  /// Um access token expirado NÃO manda para o login: o refresh acontece em
  /// segundo plano e, offline, o app continua funcionando com dados locais.
  static StartupDestination decide(SessionSnapshot s) {
    if (s.isDemo) {
      return s.biometricLockEnabled ? StartupDestination.lock : StartupDestination.home;
    }
    if (!s.hasSession || s.refreshTokenRejected) return StartupDestination.login;
    return s.biometricLockEnabled ? StartupDestination.lock : StartupDestination.home;
  }

  /// "Manter conectado" marcado → sessão vai para o armazenamento seguro.
  /// Desmarcado → sessão só em memória (morre ao fechar o app).
  static bool shouldPersist({required bool rememberMe}) => rememberMe;

  /// Erros de refresh que significam "sessão morta" (não adianta tentar de
  /// novo). Falhas de rede, por outro lado, mantêm a sessão.
  static bool isPermanentRefreshFailure({int? statusCode, String? errorCode, String? message}) {
    const fatalCodes = {
      'refresh_token_not_found',
      'refresh_token_already_used',
      'session_not_found',
      'session_expired',
      'user_not_found',
      'user_banned',
      'bad_jwt',
    };
    if (errorCode != null && fatalCodes.contains(errorCode)) return true;
    if (statusCode != null && (statusCode == 400 || statusCode == 401 || statusCode == 403)) {
      final m = (message ?? '').toLowerCase();
      return m.contains('refresh') || m.contains('session') || m.contains('jwt') || m.contains('invalid');
    }
    return false;
  }

  static String messageFor(LogoutReason reason) => switch (reason) {
        LogoutReason.none || LogoutReason.userRequested => '',
        LogoutReason.expired =>
          'Sua sessão expirou. Entre novamente — seus treinos salvos neste dispositivo continuam aqui.',
        LogoutReason.revoked =>
          'Você foi desconectado (talvez por "Sair de todos os dispositivos"). Entre novamente para continuar.',
        LogoutReason.accountDeleted => 'Conta excluída. Seus dados foram removidos.',
      };
}
