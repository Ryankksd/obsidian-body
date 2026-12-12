import 'package:supabase_flutter/supabase_flutter.dart';

/// Erro de autenticação com mensagem amigável em PT-BR.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;

  /// Converte erros do Supabase/rede em mensagens claras.
  static AuthFailure from(Object error) {
    if (error is AuthFailure) return error;
    if (error is AuthException) {
      final code = error.code ?? '';
      final msg = error.message.toLowerCase();
      if (code == 'invalid_credentials' || msg.contains('invalid login credentials')) {
        return const AuthFailure('E-mail ou senha incorretos.');
      }
      if (code == 'email_not_confirmed' || msg.contains('email not confirmed')) {
        return const AuthFailure('Confirme seu e-mail antes de entrar. Verifique sua caixa de entrada.');
      }
      if (code == 'user_already_exists' || msg.contains('already registered')) {
        return const AuthFailure('Já existe uma conta com este e-mail.');
      }
      if (code == 'weak_password' || msg.contains('password should be')) {
        return const AuthFailure('Senha fraca. Use ao menos 8 caracteres, com letras e números.');
      }
      if (code == 'over_email_send_rate_limit' || code == 'over_request_rate_limit' || error.statusCode == '429') {
        return const AuthFailure('Muitas tentativas. Aguarde alguns minutos e tente de novo.');
      }
      if (code == 'otp_expired' || msg.contains('token has expired') || msg.contains('invalid')) {
        if (msg.contains('otp') || msg.contains('token')) {
          return const AuthFailure('Código inválido ou expirado. Peça um novo.');
        }
      }
      if (code == 'same_password') return const AuthFailure('A nova senha precisa ser diferente da atual.');
      return AuthFailure(error.message);
    }
    final text = error.toString().toLowerCase();
    if (text.contains('socket') || text.contains('failed host lookup') || text.contains('network')) {
      return const AuthFailure('Sem conexão com a internet. Verifique sua rede.');
    }
    return const AuthFailure('Algo deu errado. Tente novamente.');
  }
}

/// Usuário cancelou o fluxo (não mostra erro).
class AuthCancelled extends AuthFailure {
  const AuthCancelled() : super('Login cancelado.');
}
