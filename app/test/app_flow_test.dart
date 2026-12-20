import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/data/app_state.dart';
import 'package:incentiva_br/main.dart';

void main() {
  testWidgets('entra, abre a missão de corrida e resgata pelo pop-up de continuidade', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final state = AppState(demo: true)..showIntro = false;
    final before = state.balanceCents;
    await tester.pumpWidget(IncentivaApp(state: state));

    await tester.ensureVisible(find.text('Abrir minha conta grátis'));
  await tester.tap(find.text('Abrir minha conta grátis'));
    await tester.pumpAndSettle();
    expect(find.text('Olá, Ana'), findsOneWidget);

    await tester.tap(find.text('Missões').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Correr 5 km').hitTestable().first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Resgatar R\$ 21'));
    await tester.pumpAndSettle();
    expect(find.text('Deixar rendendo ou resgatar?'), findsOneWidget);
    expect(find.text('Continuar a missão'), findsOneWidget);
    expect(find.text('Deixar rendendo'), findsOneWidget);

    await tester.ensureVisible(find.text('Resgatar R\$ 21,00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resgatar R\$ 21,00'));
    await tester.pumpAndSettle();
    expect(state.balanceCents, before + 2100);
    expect(state.byId('m1').streak, 0);
  });
}

