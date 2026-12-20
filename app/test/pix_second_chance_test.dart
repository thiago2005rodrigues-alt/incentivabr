import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/data/app_state.dart';
import 'package:incentiva_br/data/models.dart';
import 'package:incentiva_br/main.dart';

Future<void> _openPixTo(WidgetTester tester, AppState state, String contact) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(IncentivaApp(state: state));
  await tester.ensureVisible(find.text('Abrir minha conta grátis'));
  await tester.tap(find.text('Abrir minha conta grátis'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Pix').hitTestable().last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(contact).hitTestable().first);
  await tester.pumpAndSettle();
  for (final k in ['5', '0', '0', '0']) {
    await tester.tap(find.text(k).hitTestable().last);
    await tester.pump();
  }
  expect(find.text('R\$ 50,00'), findsOneWidget);
  await tester.tap(find.text('Revisar e enviar'));
  await tester.pumpAndSettle();
  expect(find.text('O que é esse gasto?'), findsOneWidget);
}

void main() {
  testWidgets('gasto com cigarro abre a segunda chance e desistir guarda o valor', (tester) async {
    final state = AppState(demo: true)..showIntro = false;
    final balance = state.balanceCents;
    final avoided = state.avoidedTotalCents;
    await _openPixTo(tester, state, 'Carlos Lima');

    await tester.tap(find.text('Cigarro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selecionar: Cigarro'));
    await tester.pumpAndSettle();

    expect(find.text('Vamos pensar duas vezes?'), findsOneWidget);
    await tester.ensureVisible(find.text('Desistir do gasto'));
    await tester.tap(find.text('Desistir do gasto'));
    await tester.pumpAndSettle();

    expect(state.balanceCents, balance);
    expect(state.avoidedTotalCents, avoided + 5000);
    expect(state.avoided.first.reason, SpendReason.cigarro);
  });

  testWidgets('gasto com mercado vai direto para a confirmação e envia com o motivo', (tester) async {
    final state = AppState(demo: true)..showIntro = false;
    final balance = state.balanceCents;
    await _openPixTo(tester, state, 'Carlos Lima');

    await tester.tap(find.text('Mercado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selecionar: Mercado'));
    await tester.pumpAndSettle();

    expect(find.text('Vamos pensar duas vezes?'), findsNothing);
    expect(find.text('Motivo: Mercado'), findsOneWidget);
    await tester.tap(find.text('Confirmar com biometria'));
    await tester.pumpAndSettle();

    expect(state.balanceCents, balance - 5000);
    expect(state.transactions.first.reason, SpendReason.mercado);
  });
}
