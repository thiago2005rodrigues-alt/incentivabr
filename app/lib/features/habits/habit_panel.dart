import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/invest_math.dart';
import '../../domain/money.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import 'craving_screen.dart';

/// Painel de uma missão de hábito: dias limpos, quanto economizou, a linha do
/// tempo da saúde (cigarro) e o botão de SOS. Sem culpa: recaída faz parte.
class HabitPanel extends StatelessWidget {
  const HabitPanel({super.key, required this.mission});

  final Mission mission;

  /// Benefícios de parar de fumar, segundo a Organização Mundial da Saúde.
  /// (dias necessários, texto)
  static const smokeTimeline = <(double, String)>[
    (0.02, '20 minutos: os batimentos e a pressão começam a baixar.'),
    (0.5, '12 horas: o monóxido de carbono no sangue volta ao normal.'),
    (14, '2 semanas: a circulação e o fôlego começam a melhorar.'),
    (30, '1 mês: menos tosse e menos falta de ar.'),
    (365, '1 ano: o risco de doença no coração cai pela metade.'),
  ];

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final m = mission;
    final habit = m.habit!;
    final days = m.streak;
    final saved = days * m.habitDailyCostCents;
    final yearSaved = m.habitDailyCostCents * 365;
    final yearInvested = InvestMath.futureValue(
      initialCents: 0,
      monthlyCents: (yearSaved / 12).round(),
      months: 12,
      yearlyRate: 0.10,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FadeSlideIn(
          child: AppCard(
            padding: const EdgeInsets.all(Space.xl),
            child: Row(
              children: [
                _DaysRing(days: days),
                const SizedBox(width: Space.xl),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(habit.cleanLabel, style: ts(14, color: C.ink3)),
                      const SizedBox(height: Space.s),
                      Text('Você já economizou', style: ts(14, color: C.ink2)),
                      Text(state.money(saved), style: ts(26, weight: FontWeight.w800, display: true, tabular: true, color: C.mata)),
                      const SizedBox(height: 4),
                      Text(
                        'Em 1 ano seriam ${state.money(yearSaved)}. Investido, cerca de ${state.money(yearInvested)}.',
                        style: ts(13, color: C.ink3, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.m),
        FadeSlideIn(
          delay: const Duration(milliseconds: 100),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => CravingScreen(missionId: m.id)),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: C.erro,
                    foregroundColor: C.on(C.erro),
                    minimumSize: const Size.fromHeight(54),
                  ),
                  icon: const Icon(PhosphorIconsRegular.lifebuoy),
                  label: const Text('A vontade apertou'),
                ),
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => confirmSlip(context, m),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  icon: const Icon(PhosphorIconsRegular.arrowCounterClockwise),
                  label: const Text('Tive uma recaída'),
                ),
              ),
            ],
          ),
        ),
        if (habit == HabitKind.cigarro) ...[
          const SectionHeader('Seu corpo agradece'),
          AppCard(
            child: Column(
              children: [
                for (final (i, (need, text)) in smokeTimeline.indexed)
                  _TimelineRow(done: days >= need || (need < 1 && days >= 1), text: text, last: i == smokeTimeline.length - 1),
                const SizedBox(height: Space.s),
                Text('Fonte: Organização Mundial da Saúde.', style: ts(12, color: C.ink3)),
              ],
            ),
          ),
        ],
        const SizedBox(height: Space.m),
        SupportNote(habit.helpLine, icon: PhosphorIconsRegular.handHeart, color: C.cofreSoft),
      ],
    );
  }
}

/// Pergunta antes de registrar uma recaída. Explica que o dinheiro continua seu.
Future<bool> confirmSlip(BuildContext context, Mission m) async {
  final state = AppScope.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Tudo bem. Recomeçar faz parte.', style: ts(20, weight: FontWeight.w800, display: true)),
      content: Text(
        'Sua sequência volta para o começo e a próxima etapa libera ${formatBRL(m.nextReleaseIfWithdrawCents)}. '
        'Nenhum real seu é perdido: o dinheiro travado continua seu. Quer registrar?',
        style: ts(15, color: C.ink2, height: 1.45),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Agora não')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Registrar e recomeçar')),
      ],
    ),
  );
  if (ok != true || !context.mounted) return false;
  state.registerSlip(m.id);
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Registrado. Amanhã é um dia novo, e a gente continua junto.')),
  );
  return true;
}

class _DaysRing extends StatelessWidget {
  const _DaysRing({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    // A volta completa é a próxima marca: 7, 30, 90, 365 dias.
    final target = [7, 30, 90, 365, 1000].firstWhere((t) => t > days, orElse: () => 1000);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: days / target),
      duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => SizedBox.square(
        dimension: 112,
        child: CustomPaint(
          painter: _RingPainter(t: t, color: C.mata, track: C.line),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$days', style: ts(36, weight: FontWeight.w800, display: true, tabular: true, height: 1)),
                Text('de $target', style: ts(12, color: C.ink3)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.t, required this.color, required this.track});

  final double t;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(6);
    final base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * t.clamp(0.0, 1.0), false, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.t != t || old.color != color;
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.done, required this.text, required this.last});

  final bool done;
  final String text;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : Space.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            done ? PhosphorIconsRegular.checkCircle : PhosphorIconsRegular.circle,
            color: done ? C.mata : C.ink3,
            size: 22,
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Text(
              text,
              style: ts(14.5, weight: done ? FontWeight.w600 : FontWeight.w400, color: done ? C.ink : C.ink2, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
