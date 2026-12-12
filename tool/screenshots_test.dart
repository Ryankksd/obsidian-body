// Gera screenshots REAIS do app (widgets de verdade, fontes reais, dados do
// Modo Demonstração) para o README.
// Uso: flutter test tool/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:obsidian_body/core/router/app_router.dart';

import '../test/helpers/harness.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    loader.addFont(Future.value(ByteData.sublistView(File(p).readAsBytesSync())));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  await _loadFont('Sora', [for (final w in [400, 600, 700, 800]) 'assets/fonts/Sora-$w.ttf']);
  await _loadFont('Inter', [for (final w in [400, 500, 600, 700]) 'assets/fonts/Inter-$w.ttf']);
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
  final icons = '$flutterRoot/bin/cache/artifacts/material_fonts/materialicons-regular.otf';
  await _loadFont('MaterialIcons', [icons]);
}

Future<void> _shot(WidgetTester tester, String name) async {
  await settle(tester, rounds: 4);
  final boundary = appBoundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('docs/screenshots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _go(WidgetTester tester, String route) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
  await settle(tester);
}

Future<void> _askVulkan(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField).last, text);
  await tester.pump();
  await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
  await tester.pump();
  for (var i = 0; i < 120; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('login', (tester) async {
    await pumpApp(tester, demo: false);
    await _shot(tester, 'login_phone');
  });

  testWidgets('login desktop', (tester) async {
    await pumpApp(tester, demo: false, screen: TestScreen.desktop);
    await _shot(tester, 'login_desktop');
  });

  testWidgets('celular', (tester) async {
    await pumpApp(tester);
    await _shot(tester, 'home_phone');
    await _go(tester, Routes.workouts);
    await _shot(tester, 'workouts_phone');
    await _go(tester, Routes.progress);
    await _shot(tester, 'progress_phone');
    await _go(tester, Routes.achievements);
    await _shot(tester, 'achievements_phone');
    await _go(tester, Routes.vulkan);
    await _askVulkan(tester, 'Monta uma ficha PPL pra mim');
    await _shot(tester, 'vulkan_phone');
    await _go(tester, Routes.workouts);
    await tester.tap(find.text('Treino livre'));
    await settle(tester, rounds: 8);
    await _shot(tester, 'session_phone');
  });

  testWidgets('desktop', (tester) async {
    await pumpApp(tester, screen: TestScreen.desktop);
    await _shot(tester, 'home_desktop');
    await _go(tester, Routes.progress);
    await _shot(tester, 'progress_desktop');
    await _go(tester, Routes.exercises);
    await _shot(tester, 'exercises_desktop');
    await _go(tester, Routes.tools);
    await _shot(tester, 'tools_desktop');
    await _go(tester, Routes.vulkan);
    await _askVulkan(tester, 'Estou estagnado no supino, o que faço?');
    await _shot(tester, 'vulkan_desktop');
  });
}
