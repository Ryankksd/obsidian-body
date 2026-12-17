// Gera os PNGs do ícone/splash/logo a partir do ObsidianLogoPainter (fonte única da marca).
// Uso: flutter test tool/generate_assets_test.dart
//      dart run flutter_launcher_icons && dart run flutter_native_splash:create
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:obsidian_body/core/widgets/obsidian_logo.dart';

Future<void> _render(String path, int size, {required bool background, double scale = 1, bool vivid = false}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final logo = size * scale;
  canvas.translate((size - logo) / 2, (size - logo) / 2);
  ObsidianLogoPainter(background: background, vivid: vivid).paint(canvas, ui.Size.square(logo));
  final image = await recorder.endRecording().toImage(size, size);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

/// Fundo do ícone adaptativo do Android (mesmo degradê do ícone, sem cantos).
Future<void> _background(String path, int size) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final rect = ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble());
  canvas.drawRect(
    rect,
    ui.Paint()
      ..shader = ui.Gradient.radial(
        rect.center.translate(0, size * 0.075),
        size * 0.67,
        const [ui.Color(0xFF6A2A14), ui.Color(0xFF2E1F3E), ui.Color(0xFF16121F)],
        const [0, 0.55, 1],
      ),
  );
  final image = await recorder.endRecording().toImage(size, size);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('gera assets da marca', () async {
    await _render('assets/images/icon.png', 1024, background: true, vivid: true);
    await _background('assets/images/icon_background.png', 1024);
    await _render('assets/images/icon_foreground.png', 1024, background: false, scale: 0.62, vivid: true);
    await _render('assets/images/splash_logo.png', 768, background: false, scale: 0.7, vivid: true);
    await _render('docs/images/logo.png', 512, background: true, vivid: true);
  });
}
