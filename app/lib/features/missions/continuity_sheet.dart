import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/models.dart';
import '../../domain/money.dart';
import '../../theme/tokens.dart';

enum ContinuityChoice { keepGoing, withdraw }

/// O pop-up antes de resgatar: "Deixar rendendo +X%" ou "Resgatar agora".
///
/// Ele faz a pessoa pensar duas vezes mostrando os números de verdade, mas o
/// botão de resgatar fica sempre visível e funciona sem pegadinha
/// (skill compliance-bcb-lgpd e Código de Defesa do Consumidor).
Future<ContinuityChoice?> showContinuitySheet(BuildContext context, Mission m) {
  return showModalBottomSheet<ContinuityChoice>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _ContinuitySheet(mission: m),
  );
}

class _ContinuitySheet extends StatelessWidget {
  const _ContinuitySheet({required this.mission});

  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final m = mission;
    final amount = m.availableToWithdrawCents;
    final keep = m.nextReleaseCents;
    final reset = m.nextReleaseIfWithdrawCents;
    final percent = reset <= 0 ? 0 : ((keep - reset) * 100 / reset).round();
    final keepSum = m.curve.preview(releasedCents: m.releasedCents, streak: m.streak, count: 3).fold(0, (a, b) => a + b);
    final resetSum = m.curve.preview(releasedCents: m.releasedCents, streak: 0, count: 3).fold(0, (a, b) => a + b);
    final lose = keepSum - resetSum;
    final reduce = MediaQuery.of(context).disableAnimations;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1),
                duration: reduce ? Duration.zero : const Duration(milliseconds: 700),
                curve: Curves.elasticOut,
                builder: (context, s, child) => Transform.scale(scale: s, child: child),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: C.ipeSoft, shape: BoxShape.circle),
                  child: Icon(PhosphorIconsRegular.plant, color: C.bolso, size: 34),
                ),
              ),
            ),
            const SizedBox(height: Space.m),
            Text(
              'Deixar rendendo ou resgatar?',
              textAlign: TextAlign.center,
              style: ts(24, weight: FontWeight.w800, display: true),
            ),
            const SizedBox(height: Space.xs),
            Text(
              'Você tem ${formatBRL(amount)} liberados nesta missão.',
              textAlign: TextAlign.center,
              style: ts(15.5, color: C.ink2),
            ),
            const SizedBox(height: Space.l),

            // Opção 1: continuar (destaque).
            Container(
              padding: const EdgeInsets.all(Space.l),
              decoration: BoxDecoration(
                color: C.mataSoft,
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: C.mata, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(PhosphorIconsRegular.trendUp, color: C.mata),
                      const SizedBox(width: Space.s),
                      Expanded(child: Text('Deixar rendendo', style: ts(17, weight: FontWeight.w800))),
                      if (percent > 0)
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: percent.toDouble()),
                          duration: reduce ? Duration.zero : const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (context, v, _) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: C.mata, borderRadius: BorderRadius.circular(99)),
                            child: Text(
                              '+${v.round()}%',
                              style: ts(15, weight: FontWeight.w800, tabular: true, color: C.onPrimary),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: Space.s),
                  Text(
                    percent > 0
                        ? 'Sua sequência de ${m.streak} continua. A próxima etapa libera ${formatBRL(keep)} em vez de ${formatBRL(reset)}.'
                        : 'Continuar mantém sua sequência, e cada etapa seguida libera mais.',
                    style: ts(14.5, color: C.ink, height: 1.4),
                  ),
                  const SizedBox(height: Space.s),
                  Text('Próximas 3 etapas: ${formatBRL(keepSum)}',
                      style: ts(14.5, weight: FontWeight.w800, color: C.mata, tabular: true)),
                  const SizedBox(height: Space.m),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(ContinuityChoice.keepGoing),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    child: const Text('Continuar a missão'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.m),

            // Opção 2: resgatar (sempre disponível).
            Container(
              padding: const EdgeInsets.all(Space.l),
              decoration: BoxDecoration(
                color: C.surface,
                borderRadius: BorderRadius.circular(Radii.card),
                border: Border.all(color: C.line, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(PhosphorIconsRegular.wallet, color: C.ink2),
                      const SizedBox(width: Space.s),
                      Expanded(child: Text('Resgatar agora', style: ts(17, weight: FontWeight.w800))),
                    ],
                  ),
                  const SizedBox(height: Space.s),
                  Text(
                    lose > 0
                        ? 'O dinheiro vai para o saldo e a sequência volta ao começo. As próximas 3 etapas liberariam ${formatBRL(resetSum)}, ${formatBRL(lose)} a menos.'
                        : 'O dinheiro vai para o saldo, pronto para usar.',
                    style: ts(14.5, color: C.ink2, height: 1.4),
                  ),
                  const SizedBox(height: Space.m),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(ContinuityChoice.withdraw),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    child: Text('Resgatar ${formatBRL(amount)}'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.m),
            Text(
              'Faltam ${m.stagesLeft} etapas para liberar seus ${formatBRLShort(m.lockedCents)}. O dinheiro é sempre seu: resgatar não tem multa.',
              textAlign: TextAlign.center,
              style: ts(13, color: C.ink3, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
