import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:obsidian_body/core/router/app_router.dart';

import '../helpers/harness.dart';

void main() {
  testWidgets('pergunta do tutorial aparece uma vez e "Agora não" fecha', (tester) async {
    await pumpApp(tester, prefs: const {});
    expect(find.text('Quer conhecer o app?'), findsOneWidget);
    await tester.tap(find.text('Agora não'));
    await settle(tester);
    expect(find.text('Quer conhecer o app?'), findsNothing);
    expect(find.text('Oi! Eu sou o Vulkan'), findsNothing);
  });

  testWidgets('"Quero ver" abre o tour e dá para avançar até o fim', (tester) async {
    await pumpApp(tester, prefs: const {});
    await tester.tap(find.text('Quero ver'));
    await settle(tester);
    expect(find.text('Oi! Eu sou o Vulkan'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Próximo'));
      await settle(tester, rounds: 2);
    }
    expect(find.text('Fala comigo!'), findsOneWidget);
    await tester.tap(find.text('Bora!'));
    await settle(tester);
    expect(find.text('Fala comigo!'), findsNothing);
  });

  testWidgets('tutorial disponível em Configurações', (tester) async {
    await pumpApp(tester);
    expect(find.text('Quer conhecer o app?'), findsNothing);
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(Routes.settings);
    await settle(tester);
    await tester.scrollUntilVisible(find.text('Como usar o app'), 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Como usar o app'));
    await settle(tester, rounds: 2);
    await tester.tap(find.text('Como usar o app'));
    await settle(tester);
    expect(find.text('Oi! Eu sou o Vulkan'), findsOneWidget);
    await tester.tap(find.text('Pular'));
    await settle(tester);
    expect(find.text('Oi! Eu sou o Vulkan'), findsNothing);
  });
}
