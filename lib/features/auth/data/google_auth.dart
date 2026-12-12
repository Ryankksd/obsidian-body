import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/env.dart';
import 'auth_failure.dart';
import 'loopback_callback.dart';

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
    final loopback = await LoopbackCallback.open();
    try {
      final oauth = await _client.auth.getOAuthSignInUrl(
        provider: OAuthProvider.google,
        redirectTo: LoopbackCallback.redirectUrl,
        queryParams: const {'prompt': 'select_account'},
      );
      final launched = await launchUrl(Uri.parse(oauth.url), mode: LaunchMode.externalApplication);
      if (!launched) throw const AuthFailure('Não foi possível abrir o navegador.');

      final params = await loopback.waitForCallback(
        timeout: const Duration(minutes: 5),
        timeoutMessage: 'Tempo esgotado no login com Google.',
        successMessage: 'Login concluído. Pode fechar esta aba e voltar ao app.',
        failureMessage: 'Login não concluído. Volte ao app e tente novamente.',
      );
      final code = params['code'];
      final error = params['error_description'] ?? params['error'];
      if (code == null) {
        if (error != null && error.contains('access_denied')) throw const AuthCancelled();
        throw AuthFailure('Login com Google não concluído${error != null ? ': $error' : '.'}');
      }
      await _client.auth.exchangeCodeForSession(code);
    } finally {
      await loopback.close();
    }
  }

  Future<void> signOut() async {
    if (!kIsWeb && Platform.isAndroid && _androidInitialized) {
      await GoogleSignIn.instance.signOut().catchError((_) {});
    }
  }
}
