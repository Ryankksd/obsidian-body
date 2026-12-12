import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian_body/features/vulkan/data/vulkan_client.dart';

void main() {
  test('junta deltas mesmo com linhas quebradas entre chunks', () async {
    final chunks = Stream.fromIterable([
      'data: {"delta":"For',
      'ja"}\n\ndata: {"delta":" seu corpo."}\n',
      ': ping\n',
      'data: [DONE]\n',
      'data: {"delta":"ignorado"}\n',
    ]);
    final out = await EdgeVulkanClient.parseSse(chunks).join();
    expect(out, 'Forja seu corpo.');
  });

  test('erro do servidor vira VulkanException', () async {
    final chunks = Stream.fromIterable(['data: {"error":"Limite diário atingido"}\n']);
    expect(
      EdgeVulkanClient.parseSse(chunks).toList(),
      throwsA(isA<VulkanException>().having((e) => e.message, 'message', contains('Limite'))),
    );
  });
}
