import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/invest_math.dart';
import '../../domain/money.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../missions/new_mission_flow.dart';

/// Pergunta "O que é esse gasto?" antes de um Pix. Devolve null se a pessoa fechar.
Future<SpendReason?> showReasonSheet(BuildContext context, {required int cents, required String to}) {
  return showModalBottomSheet<SpendReason>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ReasonSheet(cents: cents, to: to),
  );
}

class _ReasonSheet extends StatefulWidget {
  const _ReasonSheet({required this.cents, required this.to});

  final int cents;
  final String to;

  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<_ReasonSheet> {
  SpendReason? _picked;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('O que é esse gasto?', style: ts(24, weight: FontWeight.w800, display: true)),
            const SizedBox(height: Space.xs),
            Text(
              '${formatBRL(widget.cents)} para ${widget.to}. Saber para onde o dinheiro vai é o primeiro passo para ter controle.',
              style: ts(15, color: C.ink2, height: 1.4),
            ),
            const SizedBox(height: Space.l),
            LayoutBuilder(builder: (context, box) {
              final cols = box.maxWidth > 420 ? 4 : 3;
              final w = (box.maxWidth - (cols - 1) * Space.s) / cols;
              return Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                children: [
                  for (final r in SpendReason.values)
                    SizedBox(
                      width: w,
                      child: _ReasonTile(
                        reason: r,
                        selected: _picked == r,
                        onTap: () => setState(() => _picked = r),
                      ),
                    ),
                ],
              );
            }),
            const SizedBox(height: Space.xl),
            FilledButton(
              onPressed: _picked == null ? null : () => Navigator.of(context).pop(_picked),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              child: Text(_picked == null ? 'Selecione um motivo' : 'Selecionar: ${_picked!.label}'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReasonTile extends StatelessWidget {
  const _ReasonTile({required this.reason, required this.selected, required this.onTap});

  final SpendReason reason;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: reason.label,
      excludeSemantics: true,
      child: Material(
        color: selected ? C.mataSoft : C.bg,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: selected ? C.mata : Colors.transparent, width: 2),
            ),
            child: Column(
              children: [
                Icon(reason.icon, color: selected ? C.mata : C.ink2),
                const SizedBox(height: 6),
                Text(
                  reason.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: ts(13, weight: FontWeight.w600, color: selected ? C.mata : C.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// O que a pessoa decidiu na segunda chance.
enum SecondChanceResult { gaveUp, saved, send }

/// A pausa da segunda chance: mostra o custo real do gasto e oferece desistir
/// e guardar. "Enviar mesmo assim" libera depois de alguns segundos, e envia
/// normalmente: a decisão é sempre da pessoa.
class SecondChanceScreen extends StatefulWidget {
  const SecondChanceScreen({super.key, required this.reason, required this.cents, required this.to});

  final SpendReason reason;
  final int cents;
  final String to;

  @override
  State<SecondChanceScreen> createState() => _SecondChanceScreenState();
}

class _SecondChanceScreenState extends State<SecondChanceScreen> with SingleTickerProviderStateMixin {
  static const _wait = 5;
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: _wait))
    ..addListener(() => setState(() {}))
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _done(SecondChanceResult r) {
    final state = AppScope.of(context);
    if (r != SecondChanceResult.send) state.registerAvoided(widget.reason, widget.cents);
    if (r == SecondChanceResult.saved) state.invest('cofrinho', widget.cents);
    Navigator.of(context).pop(r);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final r = widget.reason;
    final monthSpent = state.spendByReason(days: 30)[r] ?? 0;
    final inYear = InvestMath.ifInvested(widget.cents);
    final suggested = r.suggestedMission == null ? null : state.templateByTitle(r.suggestedMission!);
    final hasMission = suggested != null &&
        state.activeMissions.any((m) => m.habit != null && m.habit == suggested.habit);
    final remaining = (_wait - (_c.value * _wait)).ceil();
    final canSend = _c.isCompleted;

    return Scaffold(
      appBar: AppBar(title: const Text('Segunda chance')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeSlideIn(
                  child: Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(color: C.ipeSoft, shape: BoxShape.circle),
                      child: Icon(r.icon, color: C.bolso, size: 38),
                    ),
                  ),
                ),
                const SizedBox(height: Space.l),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 60),
                  child: Text(
                    'Vamos pensar duas vezes?',
                    textAlign: TextAlign.center,
                    style: ts(26, weight: FontWeight.w800, display: true),
                  ),
                ),
                const SizedBox(height: Space.s),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 120),
                  child: Text(
                    '${formatBRL(widget.cents)} para ${widget.to}, com ${r.label.toLowerCase()}. ${r.pauseLine}',
                    textAlign: TextAlign.center,
                    style: ts(16, color: C.ink2, height: 1.45),
                  ),
                ),
                const SizedBox(height: Space.xl),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 180),
                  child: AppCard(
                    child: Column(
                      children: [
                        _Fact(
                          icon: PhosphorIconsRegular.trendUp,
                          color: C.mata,
                          text: 'Guardado e rendendo, em 1 ano viraria cerca de ${formatBRL(inYear)}.',
                        ),
                        if (monthSpent > 0)
                          _Fact(
                            icon: PhosphorIconsRegular.calendarBlank,
                            color: C.bolso,
                            text: 'Nos últimos 30 dias, ${r.label.toLowerCase()} já levou ${state.money(monthSpent)}.',
                          ),
                        if (state.avoided.isNotEmpty)
                          _Fact(
                            icon: PhosphorIconsRegular.shieldCheck,
                            color: C.cofre,
                            text: 'Você já segurou ${state.money(state.avoidedTotalCents)} em outras vezes. Dá para segurar de novo.',
                          ),
                      ],
                    ),
                  ),
                ),
                if (suggested != null && !hasMission) ...[
                  const SizedBox(height: Space.m),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 240),
                    child: AppCard(
                      color: C.mataSoft,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => NewMissionFlow(initialTemplate: suggested)),
                      ),
                      child: Row(
                        children: [
                          Icon(suggested.category == MissionCategory.habito ? PhosphorIconsRegular.flagBanner : PhosphorIconsRegular.flag, color: C.mata),
                          const SizedBox(width: Space.m),
                          Expanded(
                            child: Text.rich(TextSpan(style: ts(14.5, height: 1.4), children: [
                              const TextSpan(text: 'Que tal transformar isso numa missão? '),
                              TextSpan(text: suggested.title, style: ts(14.5, weight: FontWeight.w800)),
                              const TextSpan(text: ' libera dinheiro a cada dia que você vencer.'),
                            ])),
                          ),
                          Icon(PhosphorIconsRegular.caretRight, color: C.ink3),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: Space.xl),
                FilledButton.icon(
                  onPressed: () => _done(SecondChanceResult.saved),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  icon: const Icon(PhosphorIconsRegular.piggyBank),
                  label: Text('Desistir e guardar ${formatBRLShort(widget.cents)} no cofrinho'),
                ),
                const SizedBox(height: Space.s),
                OutlinedButton(
                  onPressed: () => _done(SecondChanceResult.gaveUp),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  child: const Text('Desistir do gasto'),
                ),
                const SizedBox(height: Space.s),
                TextButton(
                  onPressed: canSend ? () => _done(SecondChanceResult.send) : null,
                  child: Text(canSend ? 'Enviar mesmo assim' : 'Enviar mesmo assim ($remaining)'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: Space.m),
          Expanded(child: Text(text, style: ts(15, height: 1.4))),
        ],
      ),
    );
  }
}
