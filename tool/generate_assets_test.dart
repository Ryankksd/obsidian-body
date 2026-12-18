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

/// PNG transparente (frente do ícone adaptativo: o cristal inteiro já está no fundo).
Future<void> _empty(String path, int size) async {
  final image = await ui.PictureRecorder().let((r) {
    ui.Canvas(r);
    return r.endRecording().toImage(size, size);
  });
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

extension<T> on T {
  R let<R>(R Function(T) f) => f(this);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('gera assets da marca', () async {
    await _render('assets/images/icon.png', 1024, background: true, vivid: true);
    // Fundo do ícone adaptativo: cristal ampliado, sem cantos (a máscara do Android recorta).
    await _render('assets/images/icon_background.png', 1024, background: true, scale: 1.28, vivid: true);
    await _empty('assets/images/icon_foreground.png', 1024);
    await _render('assets/images/splash_logo.png', 768, background: false, scale: 0.7, vivid: true);
    await _render('assets/images/splash_android12.png', 1152, background: true, scale: 0.6, vivid: true);
    await _render('docs/images/logo.png', 512, background: true, vivid: true);
  });
}
