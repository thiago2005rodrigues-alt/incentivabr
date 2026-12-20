import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../domain/money.dart';
import '../../theme/tokens.dart';

enum ContinuityChoice { keepGoing, withdraw }

/// O pop-up "Tem certeza?" antes de resgatar.
/// Mostra com números o que a pessoa ganha ao continuar.
/// O botão de resgatar fica sempre visível (skill compliance-bcb-lgpd).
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
    final extra = keep - reset;
    final keepPreview = m.curve.preview(releasedCents: m.releasedCents, streak: m.streak, count: 3);
    final resetPreview = m.curve.preview(releasedCents: m.releasedCents, streak: 0, count: 3);
    final keepSum = keepPreview.fold(0, (a, b) => a + b);
    final resetSum = resetPreview.fold(0, (a, b) => a + b);

    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(color: C.ipeSoft, shape: BoxShape.circle),
                child: const Icon(Icons.eco_rounded, color: C.bolso, size: 34),
              ),
            ),
            const SizedBox(height: Space.l),
            Text(
              'Resgatar ${formatBRL(amount)} agora?',
              textAlign: TextAlign.center,
              style: ts(24, weight: FontWeight.w800, display: true),
            ),
            const SizedBox(height: Space.s),
            Text(
              extra > 0
                  ? 'Você está numa sequência de ${m.streak}. Se continuar, a próxima etapa libera ${formatBRL(keep)} em vez de ${formatBRL(reset)}.'
                  : 'O dinheiro é seu. Continuar mantém sua sequência e as próximas etapas liberam mais.',
              textAlign: TextAlign.center,
              style: ts(16, color: C.ink2, height: 1.45),
            ),
            const SizedBox(height: Space.l),
            Container(
              padding: const EdgeInsets.all(Space.l),
              decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  _CompareRow(
                    label: 'Se continuar',
                    detail: 'próximas 3 etapas',
                    value: formatBRL(keepSum),
                    strong: true,
                  ),
                  const SizedBox(height: Space.s),
                  _CompareRow(
                    label: 'Se resgatar agora',
                    detail: 'próximas 3 etapas',
                    value: formatBRL(resetSum),
                    strong: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: Space.m),
            Text(
              'Faltam ${m.stagesLeft} etapas para liberar seus ${formatBRLShort(m.lockedCents)}.',
              textAlign: TextAlign.center,
              style: ts(14, color: C.ink3),
            ),
            const SizedBox(height: Space.xl),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(ContinuityChoice.keepGoing),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              child: const Text('Continuar a missão'),
            ),
            const SizedBox(height: Space.s),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(ContinuityChoice.withdraw),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              child: Text('Resgatar ${formatBRL(amount)}'),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.label,
    required this.detail,
    required this.value,
    required this.strong,
  });

  final String label;
  final String detail;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          strong ? Icons.trending_up_rounded : Icons.trending_flat_rounded,
          color: strong ? C.mata : C.ink3,
          size: 20,
        ),
        const SizedBox(width: Space.s),
        Expanded(
          child: Text.rich(TextSpan(children: [
            TextSpan(text: label, style: ts(15, weight: FontWeight.w700, color: strong ? C.ink : C.ink2)),
            TextSpan(text: ' · $detail', style: ts(13, color: C.ink3)),
          ])),
        ),
        Text(
          value,
          style: ts(16, weight: FontWeight.w800, tabular: true, color: strong ? C.mata : C.ink2),
        ),
      ],
    );
  }
}
