import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/data/app_state.dart';
import 'package:incentiva_br/main.dart';

/// Abre as telas principais com a conta nova (tudo vazio) e garante que
/// nenhuma quebra nem estoura o layout.
void main() {
  testWidgets('conta nova: entrada, início, bancos, missões, pix e investir abrem sem erro', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final state = AppState()..showIntro = false;
    await tester.pumpWidget(IncentivaApp(state: state));
    await tester.pumpAndSettle();
    expect(find.textContaining('Seu dinheiro cresce quando'), findsOneWidget);

    await tester.ensureVisible(find.text('Abrir minha conta grátis'));
  await tester.tap(find.text('Abrir minha conta grátis'));
    await tester.pumpAndSettle();
    expect(find.text('Olá, Ana'), findsOneWidget);
    expect(find.text('R\$ 500,00'), findsWidgets);
    expect(find.text('Primeiros passos'), findsOneWidget);

    for (final tab in ['Bancos', 'Missões', 'Pix', 'Investir', 'Início']) {
      await tester.tap(find.text(tab).hitTestable().last);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Missões').hitTestable().last);
    await tester.pumpAndSettle();
    expect(find.text('Sua primeira missão começa aqui'), findsOneWidget);
  });
}
