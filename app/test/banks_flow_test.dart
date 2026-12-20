import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/data/app_state.dart';
import 'package:incentiva_br/main.dart';

/// Conecta um banco pelo fluxo de consentimento e percorre o painel de bancos,
/// o detalhe do banco (velas) e a central de contas.
void main() {
  testWidgets('conectar banco e ver painel, detalhe e contas', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final state = AppState()..showIntro = false;
    await tester.pumpWidget(IncentivaApp(state: state));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Explorar sem conta'));
    await tester.tap(find.text('Explorar sem conta'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bancos').hitTestable().last);
    await tester.pumpAndSettle();
    expect(find.text('Todos os seus bancos num gráfico só'), findsOneWidget);

    await tester.ensureVisible(find.text('Conectar meu primeiro banco'));
    await tester.tap(find.text('Conectar meu primeiro banco'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Nubank').last);
    await tester.tap(find.text('Nubank').last);
    await tester.pumpAndSettle();
    expect(find.text('Conectar Nubank'), findsOneWidget);
    await tester.ensureVisible(find.text('Continuar no app do Nubank'));
    await tester.tap(find.text('Continuar no app do Nubank'));
    await tester.pumpAndSettle();
    expect(state.isLinked('nubank'), isTrue);
    expect(find.text('Conectado'), findsOneWidget);

    // Conecta mais dois direto e volta ao painel.
    state.connectBank('bb');
    state.connectBank('santander');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Todo o seu dinheiro'), findsOneWidget);

    // Cartões: no formato de cartão, com o banco e o titular.
    await tester.scrollUntilVisible(find.text('Seus cartões'), 300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(find.text('VISITANTE'), findsWidgets);
    expect(find.text('Fatura atual'), findsOneWidget);
    expect(find.text('Limite usado'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Todo o seu dinheiro'), -300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(find.text('Saldo de cada banco'), findsOneWidget);

    // Modo velas.
    await tester.tap(find.byTooltip('Velas'));
    await tester.pumpAndSettle();
    expect(find.text('Velas do saldo diário'), findsOneWidget);

    // Detalhe do banco.
    await tester.scrollUntilVisible(find.text('Por banco'), 400, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    final card = find.text('Banco do Brasil');
    await tester.ensureVisible(card.last);
    await tester.tap(card.last);
    await tester.pumpAndSettle();
    expect(find.text('Saldo dia a dia'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Central de contas.
    await tester.scrollUntilVisible(find.text('Contas por prioridade'), -400, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    if (state.alerts.isNotEmpty) {
      await tester.tap(find.text('Ver todas'));
      await tester.pumpAndSettle();
      expect(find.text('Como a gente avisa'), findsOneWidget);
      expect(find.text('Atrasadas'), findsWidgets);
    }
  });
}
