// Prévia de todas as telas num celular pequeno (360 dp) com fonte do sistema
// aumentada, para achar textos cortados e layouts que não cabem.
// Uso: flutter test tool/small_phone_test.dart  → build/small/*.png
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
  await _loadFont('Sora', [
    for (final w in [400, 600, 700, 800]) 'assets/fonts/Sora-$w.ttf',
  ]);
  await _loadFont('Inter', [
    for (final w in [400, 500, 600, 700]) 'assets/fonts/Inter-$w.ttf',
  ]);
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ??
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
    File('build/small/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _go(WidgetTester tester, String route) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
  await settle(tester);
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('celular pequeno com fonte grande', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester, screen: TestScreen.smallPhone);
    Future<void> page(String route, String name, {int scrolls = 2}) async {
      await _go(tester, route);
      await _shot(tester, '${name}_0');
      for (var i = 1; i <= scrolls; i++) {
        final s = find.byType(Scrollable).evaluate().isEmpty ? null : find.byType(Scrollable).first;
        if (s == null) break;
        await tester.drag(s, const Offset(0, -560));
        await settle(tester, rounds: 2);
        await _shot(tester, '${name}_$i');
      }
    }

    await page(Routes.home, 'home', scrolls: 3);
    await page(Routes.workouts, 'workouts');
    await page(Routes.progress, 'progress', scrolls: 3);
    await page(Routes.more, 'more', scrolls: 1);
    await page(Routes.exercises, 'exercises', scrolls: 1);
    await page(Routes.history, 'history', scrolls: 1);
    await page(Routes.body, 'body', scrolls: 1);
    await page(Routes.nutrition, 'nutrition', scrolls: 1);
    await page(Routes.tools, 'tools', scrolls: 2);
    await page(Routes.achievements, 'achievements', scrolls: 1);
    await page(Routes.settings, 'settings', scrolls: 2);
    await page(Routes.vulkan, 'vulkan', scrolls: 0);
  });
}
