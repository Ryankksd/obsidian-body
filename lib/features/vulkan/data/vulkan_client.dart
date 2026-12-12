import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/env.dart';

class VulkanException implements Exception {
  const VulkanException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ChatTurn {
  const ChatTurn(this.role, this.content);
  final String role;
  final String content;
  Map<String, String> toJson() => {'role': role, 'content': content};
}

/// Fonte de respostas do Vulkan (rede ou demonstração).
abstract interface class VulkanClient {
  Stream<String> stream({required List<ChatTurn> messages, required String userName, String? context});
}

/// Cliente da Edge Function `vulkan-chat` (a chave da IA fica no servidor).
class EdgeVulkanClient implements VulkanClient {
  EdgeVulkanClient({required this.tokenProvider, http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final String? Function() tokenProvider;
  final http.Client _http;

  Uri get _endpoint => Uri.parse('${Env.supabaseUrl}/functions/v1/vulkan-chat');

  @override
  Stream<String> stream({required List<ChatTurn> messages, required String userName, String? context}) async* {
    final token = tokenProvider();
    if (token == null) throw const VulkanException('Sessão expirada. Entre novamente para falar com o Vulkan.');

    final request = http.Request('POST', _endpoint)
      ..headers.addAll({
        'Authorization': 'Bearer $token',
        'apikey': Env.supabaseAnonKey,
        'Content-Type': 'application/json',
        'Accept': 'text/event-stream',
      })
      ..body = jsonEncode({
        'messages': messages.map((m) => m.toJson()).toList(),
        'userName': userName,
        'context': ?context,
      });

    final http.StreamedResponse response;
    try {
      response = await _http.send(request).timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const VulkanException('O Vulkan demorou demais para responder. Tente de novo.');
    } catch (_) {
      throw const VulkanException('Sem conexão. O Vulkan precisa de internet para responder.');
    }

    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      String message = 'Erro ${response.statusCode} ao falar com o Vulkan.';
      try {
        final decoded = jsonDecode(body);
        if (decoded is Map && decoded['error'] is String) message = decoded['error'] as String;
      } catch (_) {}
      if (response.statusCode == 404) {
        message = 'A função do Vulkan não foi publicada no Supabase (veja docs/SETUP.md).';
      }
      throw VulkanException(message);
    }

    yield* parseSse(response.stream.transform(utf8.decoder));
  }

  /// Converte o SSE normalizado da Edge Function em deltas de texto.
  static Stream<String> parseSse(Stream<String> chunks) async* {
    var buffer = '';
    await for (final chunk in chunks) {
      buffer += chunk;
      int idx;
      while ((idx = buffer.indexOf('\n')) >= 0) {
        final line = buffer.substring(0, idx).trimRight();
        buffer = buffer.substring(idx + 1);
        if (!line.startsWith('data:')) continue;
        final data = line.substring(5).trim();
        if (data == '[DONE]') return;
        try {
          final decoded = jsonDecode(data);
          if (decoded is Map) {
            if (decoded['error'] is String) throw VulkanException(decoded['error'] as String);
            if (decoded['delta'] is String) yield decoded['delta'] as String;
          }
        } on FormatException {
          continue;
        }
      }
    }
  }
}
