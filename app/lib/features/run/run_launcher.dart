import 'package:flutter/material.dart';

// Carregado sob demanda: o mapa (flutter_map), o GPS e a tela de corrida só
// baixam quando a pessoa abre uma corrida. Deixa a primeira abertura do site leve.
import 'run_screen.dart' deferred as run show RunScreen;

/// Abre a tela de corrida/caminhada, baixando o código dela na primeira vez.
Future<void> openRun(BuildContext context, {String? missionId, bool walk = false}) async {
  try {
    await run.loadLibrary();
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Não deu para abrir o mapa agora. Confira a internet.')));
    }
    return;
  }
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => run.RunScreen(missionId: missionId, walk: walk)),
  );
}
