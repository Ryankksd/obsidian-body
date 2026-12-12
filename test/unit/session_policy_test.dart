import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian_body/features/auth/data/key_value_store.dart';
import 'package:obsidian_body/features/auth/data/secure_session_storage.dart';
import 'package:obsidian_body/features/auth/domain/session_policy.dart';

void main() {
  group('SessionPolicy.decide', () {
    test('sessão salva entra direto, sem piscar o login', () {
      expect(
        SessionPolicy.decide(const SessionSnapshot(isDemo: false, hasSession: true, biometricLockEnabled: false)),
        StartupDestination.home,
      );
    });
    test('sem sessão vai para o login', () {
      expect(
        SessionPolicy.decide(const SessionSnapshot(isDemo: false, hasSession: false, biometricLockEnabled: false)),
        StartupDestination.login,
      );
    });
    test('refresh recusado (expirado/revogado) vai para o login', () {
      expect(
        SessionPolicy.decide(const SessionSnapshot(
          isDemo: false,
          hasSession: true,
          biometricLockEnabled: true,
          refreshTokenRejected: true,
        )),
        StartupDestination.login,
      );
    });
    test('bloqueio biométrico ativo passa pela tela de desbloqueio', () {
      expect(
        SessionPolicy.decide(const SessionSnapshot(isDemo: false, hasSession: true, biometricLockEnabled: true)),
        StartupDestination.lock,
      );
    });
    test('modo demonstração sempre entra', () {
      expect(
        SessionPolicy.decide(const SessionSnapshot(isDemo: true, hasSession: false, biometricLockEnabled: false)),
        StartupDestination.home,
      );
    });
  });

  group('falhas de refresh', () {
    test('códigos fatais encerram a sessão', () {
      expect(SessionPolicy.isPermanentRefreshFailure(errorCode: 'refresh_token_not_found'), isTrue);
      expect(SessionPolicy.isPermanentRefreshFailure(errorCode: 'session_not_found'), isTrue);
      expect(SessionPolicy.isPermanentRefreshFailure(statusCode: 400, message: 'Invalid Refresh Token'), isTrue);
    });
    test('falha de rede mantém a sessão', () {
      expect(SessionPolicy.isPermanentRefreshFailure(message: 'SocketException: Failed host lookup'), isFalse);
      expect(SessionPolicy.isPermanentRefreshFailure(statusCode: 503, message: 'unavailable'), isFalse);
    });
    test('mensagens amigáveis', () {
      expect(SessionPolicy.messageFor(LogoutReason.expired), contains('expirou'));
      expect(SessionPolicy.messageFor(LogoutReason.userRequested), isEmpty);
    });
  });

  group('SecureSessionStorage ("Manter conectado")', () {
    late MemoryKeyValueStore store;
    setUp(() => store = MemoryKeyValueStore());

    test('padrão é manter conectado e persistir a sessão', () async {
      final storage = SecureSessionStorage(store);
      await storage.initialize();
      expect(storage.rememberMe, isTrue);
      await storage.persistSession('{"token":"a"}');
      expect(store.data[SecureSessionStorage.sessionKey], '{"token":"a"}');
    });

    test('sessão persistida sobrevive a um novo início do app', () async {
      final first = SecureSessionStorage(store);
      await first.initialize();
      await first.persistSession('S1');
      final second = SecureSessionStorage(store);
      await second.initialize();
      expect(await second.hasAccessToken(), isTrue);
      expect(await second.accessToken(), 'S1');
    });

    test('desmarcado: sessão só em memória, nada em disco', () async {
      final storage = SecureSessionStorage(store);
      await storage.initialize();
      await storage.setRememberMe(false);
      await storage.persistSession('S2');
      expect(await storage.accessToken(), 'S2');
      expect(store.data.containsKey(SecureSessionStorage.sessionKey), isFalse);

      // Novo início do app: sem sessão.
      final next = SecureSessionStorage(store);
      await next.initialize();
      expect(await next.hasAccessToken(), isFalse);
    });

    test('desmarcar apaga sessão salva anteriormente', () async {
      final storage = SecureSessionStorage(store);
      await storage.initialize();
      await storage.persistSession('S3');
      await storage.setRememberMe(false);
      expect(store.data.containsKey(SecureSessionStorage.sessionKey), isFalse);
    });

    test('refresh automático atualiza o token salvo', () async {
      final storage = SecureSessionStorage(store);
      await storage.initialize();
      await storage.persistSession('old');
      await storage.persistSession('refreshed');
      expect(store.data[SecureSessionStorage.sessionKey], 'refreshed');
    });

    test('sair remove a sessão salva', () async {
      final storage = SecureSessionStorage(store);
      await storage.initialize();
      await storage.persistSession('S4');
      await storage.removePersistedSession();
      expect(await storage.hasAccessToken(), isFalse);
      expect(store.data.containsKey(SecureSessionStorage.sessionKey), isFalse);
    });
  });
}
