/// Configuração injetada em tempo de build via `--dart-define` ou
/// `--dart-define-from-file=.env`. Nenhuma chave é commitada no repositório.
///
/// Sem SUPABASE_URL/SUPABASE_ANON_KEY o app abre em **Modo Demonstração**.
class Env {
  const Env._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Client ID OAuth do tipo "Web" no Google Cloud. Usado como `serverClientId`
  /// no Android (o ID token precisa ser emitido para o client Web que o
  /// Supabase conhece).
  static const String googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  /// Força o modo demonstração mesmo com chaves configuradas (útil para
  /// screenshots e testes).
  static const bool forceDemo = bool.fromEnvironment('DEMO_MODE');

  /// Porta do servidor loopback usado no login com Google no Windows.
  static const int oauthLoopbackPort = int.fromEnvironment('OAUTH_LOOPBACK_PORT', defaultValue: 53682);

  /// Deep link de retorno (e-mail de confirmação/recuperação de senha no Android).
  static const String authRedirectScheme = 'io.obsidianbody.app';
  static const String authRedirectUrl = '$authRedirectScheme://login-callback';

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty && !forceDemo;

  static bool get isDemo => !isSupabaseConfigured;
}
