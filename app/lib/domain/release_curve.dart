/// Curva de liberação de uma missão.
///
/// Regras (skill missoes-curva-liberacao):
/// - cada etapa libera [baseCents];
/// - cada etapa seguida sem resgate soma [stepCents], até [capCents];
/// - resgatar zera a sequência (a próxima etapa volta para a base);
/// - a última etapa libera só o que faltar, para fechar em [lockedCents].
/// Todos os valores em centavos.
class ReleaseCurve {
  const ReleaseCurve({
    required this.lockedCents,
    required this.baseCents,
    required this.stepCents,
    required this.capCents,
  })  : assert(lockedCents > 0),
        assert(baseCents > 0),
        assert(stepCents >= 0),
        assert(capCents >= baseCents);

  final int lockedCents;
  final int baseCents;
  final int stepCents;
  final int capCents;

  /// Valor que a próxima etapa libera, dado o total já liberado e a sequência atual.
  int nextRelease({required int releasedCents, required int streak}) {
    final remaining = lockedCents - releasedCents;
    if (remaining <= 0) return 0;
    final s = streak < 0 ? 0 : streak;
    var value = baseCents + stepCents * s;
    if (value > capCents) value = capCents;
    return value > remaining ? remaining : value;
  }

  /// Quantas etapas faltam para liberar tudo.
  /// Com [keepStreak] a pessoa nunca resgata no meio; sem, cada etapa vale a base.
  int stagesToFinish({
    required int releasedCents,
    required int streak,
    bool keepStreak = true,
  }) {
    var released = releasedCents;
    var s = streak;
    var n = 0;
    while (released < lockedCents && n < 100000) {
      released += nextRelease(releasedCents: released, streak: keepStreak ? s : 0);
      s++;
      n++;
    }
    return n;
  }

  /// Valores das próximas [count] etapas, se a pessoa continuar sem resgatar.
  List<int> preview({int releasedCents = 0, int streak = 0, int count = 10}) {
    final out = <int>[];
    var released = releasedCents;
    var s = streak;
    for (var i = 0; i < count; i++) {
      final v = nextRelease(releasedCents: released, streak: s);
      if (v <= 0) break;
      out.add(v);
      released += v;
      s++;
    }
    return out;
  }
}
