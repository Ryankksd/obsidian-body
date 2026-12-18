// Gera uma prancha do mascote Vulkan em vários estados (para revisar o visual).
// Uso: flutter test tool/mascot_preview_test.dart  → build/mascot_preview.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian_body/features/vulkan/presentation/vulkan_avatar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('prancha do mascote', () async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawRect(const ui.Rect.fromLTWH(0, 0, 1400, 760), ui.Paint()..color = const ui.Color(0xFF0B0A0F));
    // Linha 1: grande, idle em fases diferentes + piscando + pensando
    final big = [(0.1, false), (0.5, false), (0.74, false), (0.31, false), (0.15, true)];
    for (var i = 0; i < big.length; i++) {
      canvas.save();
      canvas.translate(20.0 + i * 275, 20);
      VulkanMascotPainter(t: big[i].$1, thinking: big[i].$2).paint(canvas, const ui.Size.square(260));
      canvas.restore();
    }
    // Linha 2: avatares com fundo em tamanhos de uso real
    var x = 20.0;
    for (final s in [30.0, 46.0, 52.0, 110.0, 160.0]) {
      canvas.save();
      canvas.translate(x, 320);
      VulkanMascotPainter(t: 0.0, backdrop: s < 64).paint(canvas, ui.Size.square(s));
      canvas.restore();
      x += s + 40;
    }
    canvas.save();
    canvas.translate(700, 300);
    VulkanMascotPainter(t: 0.55, thinking: true, backdrop: true).paint(canvas, const ui.Size.square(200));
    canvas.restore();
    canvas.save();
    canvas.translate(950, 300);
    VulkanMascotPainter(t: 0.5).paint(canvas, const ui.Size.square(420));
    canvas.restore();
    final image = await recorder.endRecording().toImage(1400, 760);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/mascot_preview.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
