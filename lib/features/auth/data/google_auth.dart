import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/env.dart';
import 'auth_failure.dart';

/// Login com Google nas duas plataformas:
/// - Android: Google Sign-In nativo (Credential Manager) → ID token →
///   `signInWithIdToken` no Supabase.
/// - Windows (e outros desktops): OAuth PKCE pelo navegador do sistema com
///   retorno para um servidor loopback local (127.0.0.1), que recebe o
///   `code` e troca por sessão. Não depende de registro de protocolo.
class GoogleAuth {
  GoogleAuth(this._client);

  final SupabaseClient _client;
  static bool _androidInitialized = false;

  Future<void> signIn() async {
    if (!kIsWeb && Platform.isAndroid) {
      await _signInAndroid();
    } else {
      await _signInDesktopLoopback();
    }
  }

  Future<void> _signInAndroid() async {
    if (Env.googleWebClientId.isEmpty) {
      throw const AuthFailure(
        'Login com Google não configurado: defina GOOGLE_WEB_CLIENT_ID (veja docs/SETUP.md).',
      );
    }
    final google = GoogleSignIn.instance;
    if (!_androidInitialized) {
      await google.initialize(serverClientId: Env.googleWebClientId);
      _androidInitialized = true;
    }
    final GoogleSignInAccount account;
    try {
      account = await google.authenticate(scopeHint: const ['email', 'profile']);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) throw const AuthCancelled();
      throw AuthFailure('Falha no login com Google (${e.code.name}).');
    }
    final idToken = account.authentication.idToken;
    if (idToken == null) throw const AuthFailure('O Google não retornou um token de identidade.');
    await _client.auth.signInWithIdToken(provider: OAuthProvider.google, idToken: idToken);
  }

  Future<void> _signInDesktopLoopback() async {
    HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, Env.oauthLoopbackPort);
    } on SocketException {
      throw AuthFailure(
        'A porta ${Env.oauthLoopbackPort} está em uso. Feche outros apps e tente novamente.',
      );
    }
    final redirect = 'http://127.0.0.1:${Env.oauthLoopbackPort}/auth/callback';
    try {
      final oauth = await _client.auth.getOAuthSignInUrl(
        provider: OAuthProvider.google,
        redirectTo: redirect,
        queryParams: const {'prompt': 'select_account'},
      );
      final launched = await launchUrl(Uri.parse(oauth.url), mode: LaunchMode.externalApplication);
      if (!launched) throw const AuthFailure('Não foi possível abrir o navegador.');

      final request = await server
          .firstWhere((r) => r.uri.path == '/auth/callback')
          .timeout(const Duration(minutes: 5), onTimeout: () => throw const AuthFailure('Tempo esgotado no login com Google.'));

      final code = request.uri.queryParameters['code'];
      final error = request.uri.queryParameters['error_description'] ?? request.uri.queryParameters['error'];
      request.response
        ..statusCode = 200
        ..headers.contentType = ContentType.html
        ..write(_callbackHtml(success: code != null));
      await request.response.close();

      if (code == null) {
        if (error != null && error.contains('access_denied')) throw const AuthCancelled();
        throw AuthFailure('Login com Google não concluído${error != null ? ': $error' : '.'}');
      }
      await _client.auth.exchangeCodeForSession(code);
    } finally {
      await server.close(force: true);
    }
  }

  Future<void> signOut() async {
    if (!kIsWeb && Platform.isAndroid && _androidInitialized) {
      await GoogleSignIn.instance.signOut().catchError((_) {});
    }
  }

  static String _callbackHtml({required bool success}) => '''
<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><title>Obsidian Body</title>
<style>body{margin:0;height:100vh;display:grid;place-items:center;background:#08080A;color:#F3F0EB;font-family:Segoe UI,Arial,sans-serif}
.c{text-align:center}.t{font-size:28px;font-weight:800;letter-spacing:-.5px}.s{color:#A5A3B0;margin-top:8px}
.l{width:64px;height:4px;margin:20px auto;border-radius:4px;background:linear-gradient(90deg,#C2360C,#FF5F1F,#FFA43A)}</style></head>
<body><div class="c"><div class="t">OBSIDIAN BODY</div><div class="l"></div>
<div class="s">${success ? 'Login concluído. Pode fechar esta aba e voltar ao app.' : 'Login não concluído. Volte ao app e tente novamente.'}</div></div></body></html>''';
}
