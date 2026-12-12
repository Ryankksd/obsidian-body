import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:obsidian_body/core/widgets/obsidian_widgets.dart';

import '../helpers/harness.dart';

void main() {
  testWidgets('sem sessão salva abre o login com Google, e-mail e "Manter conectado" marcado', (tester) async {
    await pumpApp(tester, demo: false);
    expect(find.text('Entrar com Google'), findsOneWidget);
    expect(find.text('Forje seu corpo.'), findsWidgets);
    expect(find.widgetWithText(TextFormField, 'E-mail'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Senha'), findsOneWidget);
    final remember = tester.widget<Checkbox>(find.byKey(const Key('remember_me')));
    expect(remember.value, isTrue, reason: '"Manter conectado" vem marcado por padrão');
  });

  testWidgets('valida campos vazios sem chamar o servidor', (tester) async {
    final h = await pumpApp(tester, demo: false);
    await tester.tap(find.widgetWithText(LavaButton, 'Entrar'));
    await settle(tester);
    expect((h.auth as FakeAuthRepository).calls.where((c) => c.startsWith('email:')), isEmpty);
  });

  testWidgets('desmarcar "Manter conectado" é aplicado antes do login e entra no app', (tester) async {
    final h = await pumpApp(tester, demo: false);
    final fake = h.auth as FakeAuthRepository;
    await tester.enterText(find.widgetWithText(TextFormField, 'E-mail'), 'atleta@exemplo.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Senha'), 'SenhaForte123');
    await tester.tap(find.byKey(const Key('remember_me')));
    await tester.pump();
    await tester.tap(find.widgetWithText(LavaButton, 'Entrar'));
    await settle(tester, rounds: 10);
    expect(fake.calls, containsAllInOrder(['remember:false', 'email:atleta@exemplo.com']));
    expect(find.text('Entrar com Google'), findsNothing, reason: 'navegou para o app');
  });
}
