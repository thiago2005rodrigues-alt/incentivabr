import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../theme/phosphor.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/invest_math.dart';
import '../../domain/money.dart';
import '../../theme/tokens.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';

/// Investir: quanto já tem, quanto rendeu, o simulador do futuro e a vitrine.
///
/// INTEGRAÇÃO (fase 2): `AppState.products` e as posições vêm do parceiro
/// regulado (API de investimentos do BaaS). As taxas mostradas hoje são de
/// EXEMPLO e estão marcadas assim na tela. Trocar por taxa real com data.
class InvestScreen extends StatelessWidget {
  const InvestScreen({super.key, this.standalone = false});

  /// true quando aberta por cima de outra tela (mostra o botão de voltar).
  final bool standalone;

  static const _cheers = [
    'Quem investe todo mês, mesmo pouco, chega mais longe do que quem espera sobrar muito.',
    'O seu eu do futuro agradece cada real de hoje.',
    'Constância vence valor. Continue, que os juros trabalham com você.',
    'Começar já foi a parte mais difícil. Agora é manter o ritmo.',
  ];

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final cheer = _cheers[DateTime.now().day % _cheers.length];
    final goalProgress = (state.investedThisMonthCents / state.monthlyInvestGoalCents).clamp(0.0, 1.0);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: standalone,
        title: Text('Investir', style: ts(24, weight: FontWeight.w800, display: true)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeSlideIn(
                  child: AppCard(
                    color: C.mata,
                    padding: const EdgeInsets.all(Space.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total investido', style: ts(14, color: C.onPrimary.withValues(alpha: 0.85))),
                        const SizedBox(height: 4),
                        state.hideValues
                            ? Text('R\$ ••••', style: ts(34, weight: FontWeight.w800, display: true, color: C.onPrimary))
                            : CountUp(
                                cents: state.investedTotalCents,
                                format: formatBRL,
                                style: ts(34, weight: FontWeight.w800, display: true, tabular: true, color: C.onPrimary),
                              ),
                        const SizedBox(height: Space.s),
                        if (state.investedTotalCents > 0)
                        Row(
                          children: [
                            Icon(PhosphorIconsRegular.trendUp, size: 18, color: C.onPrimary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${state.money(state.investedYieldCents)} de rendimento até agora',
                                style: ts(14, weight: FontWeight.w600, color: C.onPrimary),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Space.l),
                        Row(
                          children: [
                            _Flame(count: state.investStreakMonths),
                            const SizedBox(width: Space.m),
                            Expanded(
                              child: Text(
                                state.investStreakMonths == 0
                                    ? 'Comece sua sequência este mês'
                                    : '${state.investStreakMonths} ${state.investStreakMonths == 1 ? 'mês seguido' : 'meses seguidos'} investindo',
                                style: ts(15, weight: FontWeight.w700, color: C.onPrimary),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Space.m),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: goalProgress,
                            minHeight: 8,
                            color: C.ipe,
                            backgroundColor: C.onPrimary.withValues(alpha: 0.25),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          goalProgress >= 1
                              ? 'Meta do mês batida. Que orgulho!'
                              : '${state.money(state.investedThisMonthCents)} de ${state.money(state.monthlyInvestGoalCents)} na meta deste mês',
                          style: ts(13, color: C.onPrimary.withValues(alpha: 0.9)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Space.m),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 100),
                  child: SupportNote(cheer, icon: PhosphorIconsRegular.sparkle),
                ),
                if (state.investments.isNotEmpty) ...[
                  const SectionHeader('Seus objetivos'),
                  for (final (i, inv) in state.investments.indexed)
                    FadeSlideIn(
                      delay: Duration(milliseconds: 160 + i * 70),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: Space.s),
                        child: _PositionCard(inv: inv),
                      ),
                    ),
                ],
                const SectionHeader('Simulador do futuro'),
                const _Simulator(),
                const SectionHeader('Onde investir'),
                for (final p in AppState.products)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.s),
                    child: _ProductCard(product: p),
                  ),
                const SizedBox(height: Space.l),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(PhosphorIconsRegular.info, size: 18, color: C.ink3),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: Text(
                        'Versão de demonstração: produtos, taxas e rendimentos são de exemplo. Na versão final eles vêm de uma '
                        'instituição autorizada pelo Banco Central, com a taxa do dia. Rentabilidade passada não '
                        'garante rentabilidade futura, e isto não é recomendação de investimento.',
                        style: ts(12.5, color: C.ink3, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Chama da sequência: entra com um pulo e fica.
class _Flame extends StatelessWidget {
  const _Flame({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 900),
      curve: Curves.elasticOut,
      builder: (context, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: C.ipe, shape: BoxShape.circle),
        child: Icon(PhosphorIconsRegular.fire, color: const Color(0xFF3A2400), semanticLabel: '$count meses'),
      ),
    );
  }
}

class _PositionCard extends StatelessWidget {
  const _PositionCard({required this.inv});

  final Investment inv;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return AppCard(
      onTap: () => showInvestSheet(context, inv.product),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: C.mataSoft, borderRadius: BorderRadius.circular(14)),
            child: Icon(inv.product.kind.icon, color: C.mata),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(inv.goal ?? inv.product.name, style: ts(15.5, weight: FontWeight.w700)),
                Text(inv.product.name, style: ts(13, color: C.ink3)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(state.money(inv.totalCents), style: ts(15.5, weight: FontWeight.w800, tabular: true)),
              Text(
                '+${state.hideValues ? '••••' : formatBRL(inv.yieldCents, symbol: false)}',
                style: ts(13, weight: FontWeight.w700, color: C.mata, tabular: true),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Simulator extends StatefulWidget {
  const _Simulator();

  @override
  State<_Simulator> createState() => _SimulatorState();
}

class _SimulatorState extends State<_Simulator> {
  int _monthly = 20000;
  int _years = 10;
  static const _rate = 0.10;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final months = _years * 12;
    final initial = state.investedTotalCents;
    final full = InvestMath.series(initialCents: initial, monthlyCents: _monthly, months: months, yearlyRate: _rate);
    final step = math.max(1, months ~/ 24);
    final sampled = [for (var i = 0; i <= months; i += step) full[i]];
    final contributed = [
      for (var i = 0; i <= months; i += step) InvestMath.contributed(initialCents: initial, monthlyCents: _monthly, months: i),
    ];
    final end = full.last;
    final put = InvestMath.contributed(initialCents: initial, monthlyCents: _monthly, months: months);
    return AppCard(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(TextSpan(style: ts(15, color: C.ink2, height: 1.45), children: [
            const TextSpan(text: 'Guardando '),
            TextSpan(text: formatBRLShort(_monthly), style: ts(15, weight: FontWeight.w800, color: C.ink, tabular: true)),
            TextSpan(text: ' por mês, em $_years ${_years == 1 ? 'ano' : 'anos'} você teria'),
          ])),
          const SizedBox(height: Space.xs),
          Text(formatBRL(end), style: ts(32, weight: FontWeight.w800, display: true, tabular: true, color: C.mata)),
          Text(
            'Você colocou ${formatBRLShort(put)}. Os outros ${formatBRLShort(end - put)} são rendimento.',
            style: ts(13.5, color: C.ink2),
          ),
          const SizedBox(height: Space.l),
          AreaLineChart(values: sampled, secondary: contributed),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.l,
            runSpacing: Space.xs,
            children: [
              _Key(color: C.mata, label: 'Com rendimento'),
              _Key(color: C.ink3, label: 'Só o que você guardou'),
            ],
          ),
          const SizedBox(height: Space.l),
          Text('Por mês', style: ts(14, weight: FontWeight.w600)),
          Slider(
            value: _monthly.toDouble(),
            min: 5000,
            max: 200000,
            divisions: 39,
            label: formatBRLShort(_monthly),
            onChanged: (v) => setState(() => _monthly = (v / 5000).round() * 5000),
          ),
          Text('Por quanto tempo', style: ts(14, weight: FontWeight.w600)),
          Slider(
            value: _years.toDouble(),
            min: 1,
            max: 30,
            divisions: 29,
            label: '$_years ${_years == 1 ? 'ano' : 'anos'}',
            onChanged: (v) => setState(() => _years = v.round()),
          ),
          Text('Simulação com taxa de exemplo de 10% ao ano, sem impostos. Não é promessa de rendimento.',
              style: ts(12.5, color: C.ink3)),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 14, height: 4, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 6),
        Text(label, style: ts(12.5, color: C.ink2)),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product});

  final InvestProduct product;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => showInvestSheet(context, product),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: C.cofreSoft, borderRadius: BorderRadius.circular(14)),
            child: Icon(product.kind.icon, color: C.cofre),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name, style: ts(15.5, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(product.goodFor, style: ts(13, color: C.ink3)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _Tag(product.liquidity),
                    _Tag(product.riskLabel),
                    _Tag('a partir de ${formatBRLShort(product.minCents)}'),
                  ],
                ),
              ],
            ),
          ),
          Icon(PhosphorIconsRegular.caretRight, color: C.ink3),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(99)),
      child: Text(text, style: ts(12, weight: FontWeight.w600, color: C.ink2)),
    );
  }
}

/// Folha para investir num produto (ou ver a posição dele).
Future<void> showInvestSheet(BuildContext context, InvestProduct product) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _InvestSheet(product: product),
  );
}

class _InvestSheet extends StatefulWidget {
  const _InvestSheet({required this.product});

  final InvestProduct product;

  @override
  State<_InvestSheet> createState() => _InvestSheetState();
}

class _InvestSheetState extends State<_InvestSheet> {
  int _cents = 5000;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = widget.product;
    final tooMuch = _cents > state.balanceCents;
    final tooLittle = _cents < p.minCents;
    final inOneYear = InvestMath.ifInvested(_cents, yearlyRate: p.exampleYearlyRate);
    final position = state.investments.where((i) => i.product.id == p.id).firstOrNull;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.l + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(p.kind.icon, color: C.cofre, size: 28),
                const SizedBox(width: Space.s),
                Expanded(child: Text(p.name, style: ts(22, weight: FontWeight.w800, display: true))),
              ],
            ),
            const SizedBox(height: Space.s),
            Text(p.description, style: ts(15, color: C.ink2, height: 1.45)),
            const SizedBox(height: Space.m),
            Wrap(spacing: 6, runSpacing: 4, children: [_Tag(p.liquidity), _Tag(p.riskLabel)]),
            if (position != null) ...[
              const SizedBox(height: Space.m),
              Text('Você tem ${state.money(position.totalCents)} aqui.', style: ts(15, weight: FontWeight.w700)),
            ],
            const SizedBox(height: Space.xl),
            Center(
              child: Text(
                formatBRL(_cents),
                style: ts(38, weight: FontWeight.w800, display: true, tabular: true, color: tooMuch ? C.erro : C.ink),
              ),
            ),
            Center(
              child: Text(
                tooMuch
                    ? 'Seu saldo é ${formatBRL(state.balanceCents)}.'
                    : tooLittle
                        ? 'O mínimo aqui é ${formatBRL(p.minCents)}.'
                        : 'Em 1 ano, viraria cerca de ${formatBRL(inOneYear)} (exemplo).',
                style: ts(14, color: tooMuch || tooLittle ? C.erro : C.mata, weight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: Space.m),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: Space.s,
              runSpacing: Space.s,
              children: [
                for (final v in const [2000, 5000, 10000, 20000, 50000])
                  ChoiceChip(
                    label: Text(formatBRLShort(v)),
                    selected: _cents == v,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _cents = v),
                  ),
              ],
            ),
            const SizedBox(height: Space.xl),
            FilledButton.icon(
              onPressed: tooMuch || tooLittle || _busy
                  ? null
                  : () {
                      setState(() => _busy = true);
                      final ok = state.invest(p.id, _cents);
                      final messenger = ScaffoldMessenger.of(context);
                      Navigator.of(context).pop();
                      messenger.showSnackBar(SnackBar(
                        content: Text(ok
                            ? '${formatBRL(_cents)} investidos. Seu futuro agradece!'
                            : 'Não deu para investir agora. Confira o saldo.'),
                      ));
                    },
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              icon: const Icon(PhosphorIconsRegular.trendUp),
              label: Text('Investir ${formatBRLShort(_cents)}'),
            ),
            if (position != null) ...[
              const SizedBox(height: Space.s),
              OutlinedButton(
                onPressed: _busy || position.totalCents <= 0
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final ok = await _confirmRedeem(context, position);
                        if (ok != true || !context.mounted) return;
                        setState(() => _busy = true);
                        final value = math.min(_cents, position.totalCents);
                        state.redeem(p.id, value);
                        Navigator.of(context).pop();
                        messenger.showSnackBar(SnackBar(content: Text('${formatBRL(value)} voltaram para o saldo.')));
                      },
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                child: Text('Resgatar ${formatBRLShort(math.min(_cents, position.totalCents))}'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Uma pausa antes de tirar dinheiro do investimento. O resgate continua possível.
  Future<bool?> _confirmRedeem(BuildContext context, Investment pos) {
    final value = math.min(_cents, pos.totalCents);
    final lost = InvestMath.ifInvested(value, months: 60, yearlyRate: pos.product.exampleYearlyRate) - value;
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Tirar ${formatBRL(value)} do investimento?', style: ts(20, weight: FontWeight.w800, display: true)),
        content: Text(
          'Deixando esse valor rendendo por mais 5 anos, ele ganharia cerca de ${formatBRL(lost)} (exemplo). '
          'O dinheiro é seu e você decide.',
          style: ts(15, color: C.ink2, height: 1.45),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Deixar rendendo')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Resgatar')),
        ],
      ),
    );
  }
}
