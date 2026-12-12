import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../../core/config/env.dart';
import 'auth_failure.dart';

/// Servidor local (127.0.0.1) que recebe o retorno do navegador no desktop.
///
/// Usado no Windows, onde não há deep link: o login com Google e o link de
/// recuperação de senha redirecionam para `http://127.0.0.1:<porta>/auth/callback`
/// e o app recebe o `code` (PKCE) por aqui.
class LoopbackCallback {
  LoopbackCallback._(this._server);

  final HttpServer _server;

  static String get redirectUrl => 'http://127.0.0.1:${Env.oauthLoopbackPort}/auth/callback';

  /// Desktop (Windows, Linux, macOS) usa loopback; Android usa deep link.
  static bool get isDesktop => !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  static Future<LoopbackCallback> open() async {
    try {
      return LoopbackCallback._(await HttpServer.bind(InternetAddress.loopbackIPv4, Env.oauthLoopbackPort));
    } on SocketException {
      throw AuthFailure('A porta ${Env.oauthLoopbackPort} está em uso. Feche outros apps e tente novamente.');
    }
  }

  /// Espera o navegador chegar em /auth/callback, responde com uma página
  /// amigável e devolve os parâmetros recebidos.
  Future<Map<String, String>> waitForCallback({
    required Duration timeout,
    required String timeoutMessage,
    required String successMessage,
    required String failureMessage,
  }) async {
    final request = await _server
        .firstWhere((r) => r.uri.path == '/auth/callback')
        .timeout(timeout, onTimeout: () => throw AuthFailure(timeoutMessage));
    final params = request.uri.queryParameters;
    final ok = params['code'] != null;
    request.response
      ..statusCode = 200
      ..headers.contentType = ContentType.html
      ..write(_html(ok ? successMessage : failureMessage));
    await request.response.close();
    return params;
  }

  Future<void> close() => _server.close(force: true);

  static String _html(String message) => '''
<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><title>Obsidian Body</title>
<style>body{margin:0;height:100vh;display:grid;place-items:center;background:#08080A;color:#F3F0EB;font-family:Segoe UI,Arial,sans-serif}
.c{text-align:center;max-width:420px;padding:24px}.t{font-size:28px;font-weight:800;letter-spacing:-.5px}.s{color:#A5A3B0;margin-top:8px;line-height:1.5}
.l{width:64px;height:4px;margin:20px auto;border-radius:4px;background:linear-gradient(90deg,#C2360C,#FF5F1F,#FFA43A)}</style></head>
<body><div class="c"><div class="t">OBSIDIAN BODY</div><div class="l"></div><div class="s">$message</div></div></body></html>''';
}
