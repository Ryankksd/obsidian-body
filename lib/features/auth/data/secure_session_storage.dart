import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/session_policy.dart';
import 'key_value_store.dart';

/// Armazena a sessão do Supabase respeitando "Manter conectado".
///
/// - Marcado (padrão): a sessão (access + refresh token) vai para o
///   armazenamento seguro do sistema e sobrevive ao fechamento do app.
/// - Desmarcado: a sessão fica apenas em memória.
///
/// Nunca grava tokens em texto puro (SharedPreferences, arquivos etc.).
class SecureSessionStorage extends LocalStorage {
  SecureSessionStorage(this._store);

  static const sessionKey = 'ob_supabase_session';
  static const rememberKey = 'ob_remember_me';

  final KeyValueStore _store;
  String? _memorySession;
  bool _rememberMe = true;
  bool _initialized = false;

  bool get rememberMe => _rememberMe;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    final flag = await _store.read(rememberKey);
    _rememberMe = flag == null ? true : flag == 'true';
    if (!_rememberMe) {
      // Sessão de uma execução anterior sem "manter conectado" nunca deve
      // existir em disco — garantimos a limpeza.
      await _store.delete(sessionKey);
    }
    _initialized = true;
  }

  /// Chamado na tela de login antes de autenticar.
  Future<void> setRememberMe(bool value) async {
    _rememberMe = value;
    await _store.write(rememberKey, value.toString());
    if (!SessionPolicy.shouldPersist(rememberMe: value)) {
      await _store.delete(sessionKey);
    } else if (_memorySession != null) {
      await _store.write(sessionKey, _memorySession!);
    }
  }

  @override
  Future<bool> hasAccessToken() async => (await accessToken()) != null;

  @override
  Future<String?> accessToken() async {
    if (_memorySession != null) return _memorySession;
    if (!_rememberMe) return null;
    _memorySession = await _store.read(sessionKey);
    return _memorySession;
  }

  @override
  Future<void> persistSession(String persistSessionString) async {
    _memorySession = persistSessionString;
    if (SessionPolicy.shouldPersist(rememberMe: _rememberMe)) {
      await _store.write(sessionKey, persistSessionString);
    }
  }

  @override
  Future<void> removePersistedSession() async {
    _memorySession = null;
    await _store.delete(sessionKey);
  }
}
