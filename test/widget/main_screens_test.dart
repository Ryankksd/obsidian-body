import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:obsidian_body/core/router/app_router.dart';
import 'package:obsidian_body/core/widgets/obsidian_widgets.dart';

import '../helpers/harness.dart';

Future<void> go(WidgetTester tester, String route) async {
  GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
  await settle(tester);
}

void main() {
  for (final screen in TestScreen.values) {
    group('Modo Demonstração (${screen.name})', () {
      testWidgets('abre direto no Início com dados de exemplo', (tester) async {
        await pumpApp(tester, screen: screen);
        expect(find.text('Entrar com Google'), findsNothing);
        expect(find.textContaining('Atleta'), findsWidgets);
      });

      testWidgets('todas as telas principais renderizam sem erros', (tester) async {
        await pumpApp(tester, screen: screen);
        const expectations = {
          Routes.workouts: 'Push Pull Legs',
          Routes.progress: 'Progresso',
          Routes.vulkan: 'Vulkan',
          Routes.more: 'Ferramentas',
          Routes.exercises: 'Exercícios',
          Routes.history: 'Histórico',
          Routes.tools: 'anilhas',
          Routes.body: 'Medidas',
          Routes.nutrition: 'Nutrição',
          Routes.achievements: 'Rocha Bruta',
          Routes.settings: 'Configurações',
        };
        for (final entry in expectations.entries) {
          await go(tester, entry.key);
          expect(find.textContaining(entry.value), findsWidgets, reason: 'rota ${entry.key}');
          expect(tester.takeException(), isNull, reason: 'rota ${entry.key}');
        }
      });
    });
  }

  testWidgets('iniciar um treino livre abre o modo treino ativo', (tester) async {
    await pumpApp(tester);
    await go(tester, Routes.workouts);
    await tester.tap(find.text('Treino livre'));
    await settle(tester, rounds: 10);
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Finalizar'), findsWidgets);
  });

  testWidgets('ficha de exemplo inicia com exercícios e cargas da última vez', (tester) async {
    await pumpApp(tester);
    await go(tester, Routes.workouts);
    final start = find.widgetWithText(LavaButton, 'Iniciar treino');
    await tester.scrollUntilVisible(start.first, 200, scrollable: find.byType(Scrollable).first);
    // Aciona o botão diretamente (pode ficar sob a barra de navegação inferior).
    tester.widget<LavaButton>(start.first).onPressed!();
    await settle(tester, rounds: 10);
    expect(find.textContaining('Finalizar'), findsWidgets);
    expect(find.textContaining('Última vez'), findsWidgets);
  });

  testWidgets('Vulkan recusa pedido fora de treino e responde cumprimento', (tester) async {
    await pumpApp(tester);
    await go(tester, Routes.vulkan);
    Future<void> ask(String text) async {
      await tester.enterText(find.byType(TextField).last, text);
      await tester.pump();
      await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
      await settle(tester, rounds: 8);
    }

    await ask('faz meu trabalho de história');
    expect(find.textContaining(RegExp('território|ficar devendo|minha praia')), findsOneWidget);
    await ask('oi');
    expect(find.textContaining(RegExp('Bora treinar|Em que posso|Qual é a boa')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
