import 'package:flutter/material.dart';
import '../../theme/phosphor.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/invest_math.dart';
import '../../domain/money.dart';
import '../../theme/theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/mascot.dart';
import '../invest/invest_screen.dart';

const _months = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

/// "Meus gastos": para onde o dinheiro foi, quanto os hábitos custaram e
/// quanto a pessoa já segurou. Tudo com gráficos simples.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final byReason = state.spendByReason(days: _days).entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = byReason.fold<int>(0, (s, e) => s + e.value);
    final habit = state.habitSpendCents(days: _days);
    final monthly = state.monthlyOut(months: 6);
    final habitYear = habit * (365 / _days);
    final habitInvested = InvestMath.futureValue(
      initialCents: 0,
      monthlyCents: (habitYear / 12).round(),
      months: 12,
      yearlyRate: 0.10,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Meus gastos')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 7, label: Text('7 dias')),
                    ButtonSegment(value: 30, label: Text('30 dias')),
                    ButtonSegment(value: 90, label: Text('90 dias')),
                  ],
                  selected: {_days},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => setState(() => _days = v.first),
                ),
                const SizedBox(height: Space.l),
                FadeSlideIn(
                  child: AppCard(
                    padding: const EdgeInsets.all(Space.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Para onde foi o dinheiro', style: ts(17, weight: FontWeight.w700)),
                        const SizedBox(height: Space.l),
                        if (total == 0)
                          Padding(
                            padding: const EdgeInsets.all(Space.s),
                            child: Row(
                              children: [
                                const Mascot(mood: MascotMood.calm, size: 76),
                                const SizedBox(width: Space.m),
                                Expanded(
                                  child: Text(
                                    'Nenhum gasto nesse período. Quando você fizer um Pix e escolher o motivo, '
                                    'ele aparece aqui no gráfico.',
                                    style: ts(14.5, color: C.ink2, height: 1.4),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          LayoutBuilder(builder: (context, box) {
                            final wide = box.maxWidth > 420;
                            final chart = DonutChart(
                              key: ValueKey(_days),
                              size: 170,
                              centerTop: state.hideValues ? 'R\$ ••••' : formatBRLShort(total),
                              centerBottom: 'em $_days dias',
                              slices: [
                                for (final e in byReason)
                                  DonutSlice(label: e.key.label, value: e.value, color: e.key.color, icon: e.key.icon),
                              ],
                            );
                            final legend = Column(
                              children: [
                                for (final e in byReason.take(7))
                                  _LegendRow(reason: e.key, cents: e.value, percent: e.value * 100 / total),
                              ],
                            );
                            return wide
                                ? Row(children: [chart, const SizedBox(width: Space.xl), Expanded(child: legend)])
                                : Column(children: [Center(child: chart), const SizedBox(height: Space.l), legend]);
                          }),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Space.m),
                if (habit > 0)
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 120),
                    child: AppCard(
                      color: C.ipeSoft,
                      padding: const EdgeInsets.all(Space.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(PhosphorIconsRegular.fire, color: C.bolso),
                              const SizedBox(width: Space.s),
                              Expanded(child: Text('Hábitos que pesam', style: ts(17, weight: FontWeight.w700))),
                            ],
                          ),
                          const SizedBox(height: Space.s),
                          Text.rich(
                            TextSpan(style: ts(15, color: C.ink, height: 1.45), children: [
                              const TextSpan(text: 'Cigarro, apostas, bebida, delivery e impulso somaram '),
                              TextSpan(text: state.money(habit), style: ts(15, weight: FontWeight.w800, tabular: true)),
                              TextSpan(text: ' em $_days dias. No ritmo de um ano, guardado e rendendo, viraria cerca de '),
                              TextSpan(
                                text: state.money(habitInvested),
                                style: ts(15, weight: FontWeight.w800, tabular: true, color: C.mata),
                              ),
                              const TextSpan(text: '.'),
                            ]),
                          ),
                          const SizedBox(height: Space.s),
                          Text('Simulação com taxa de exemplo de 10% ao ano.', style: ts(12.5, color: C.ink3)),
                          const SizedBox(height: Space.m),
                          FilledButton.tonalIcon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => const InvestScreen(standalone: true)),
                            ),
                            icon: const Icon(PhosphorIconsRegular.trendUp),
                            label: const Text('Ver onde investir'),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: Space.m),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 220),
                  child: AppCard(
                    padding: const EdgeInsets.all(Space.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Saídas por mês', style: ts(17, weight: FontWeight.w700)),
                        const SizedBox(height: Space.xs),
                        Text('Pix e cartão. O mês atual em destaque.', style: ts(13, color: C.ink3)),
                        const SizedBox(height: Space.l),
                        if (monthly.every((m) => m.$2 == 0))
                          Text('Ainda sem saídas. Seu gráfico começa no primeiro gasto.', style: ts(14, color: C.ink3))
                        else
                        BarChart(
                          values: [for (final m in monthly) m.$2],
                          labels: [for (final m in monthly) _months[m.$1.month - 1]],
                          valueLabel: state.hideValues ? null : (v) => formatBRLShort((v / 100).round() * 100),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Space.m),
                if (state.avoided.isNotEmpty)
                FadeSlideIn(
                  delay: const Duration(milliseconds: 320),
                  child: AppCard(
                    color: C.mataSoft,
                    padding: const EdgeInsets.all(Space.xl),
                    child: Row(
                      children: [
                        Icon(PhosphorIconsRegular.shieldCheck, color: C.mata, size: 30),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Você segurou ${state.money(state.avoidedTotalCents)}',
                                  style: ts(17, weight: FontWeight.w800, tabular: true)),
                              const SizedBox(height: 2),
                              Text(
                                '${state.avoided.length} ${state.avoided.length == 1 ? 'vez' : 'vezes'} você pensou duas vezes e desistiu de um gasto. Isso é força.',
                                style: ts(14, color: C.ink2, height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.reason, required this.cents, required this.percent});

  final SpendReason reason;
  final int cents;
  final double percent;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: reason.color, shape: BoxShape.circle)),
          const SizedBox(width: Space.s),
          Icon(reason.icon, size: 17, color: C.ink2),
          const SizedBox(width: 6),
          Expanded(child: Text(reason.label, style: ts(14, weight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis)),
          Text('${percent.round()}%', style: ts(13, color: C.ink3, tabular: true)),
          const SizedBox(width: Space.s),
          Text(state.money(cents), style: ts(14, weight: FontWeight.w700, tabular: true)),
        ],
      ),
    );
  }
}
