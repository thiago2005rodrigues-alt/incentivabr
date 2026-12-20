import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/open_finance.dart';
import '../../domain/reminders.dart';
import '../../theme/phosphor.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/duo_icon.dart';
import '../../widgets/mascot.dart';
import '../open_finance/open_finance_screen.dart';
import 'bank_widgets.dart';

/// Central de avisos: todas as contas de todos os bancos, por prioridade.
/// Atrasadas primeiro, depois as que vencem hoje, depois as próximas. A
/// antecedência do aviso depende do valor (veja Reminders).
class BillsScreen extends StatelessWidget {
  const BillsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final today = state.now;
    final all = state.allBills;
    final overdue = all.where((b) => !b.paid && Reminders.daysUntil(b, today) < 0).toList();
    final dueToday = all.where((b) => !b.paid && Reminders.daysUntil(b, today) == 0).toList();
    final soon = all.where((b) => !b.paid && Reminders.daysUntil(b, today) > 0).toList();
    final paid = all.where((b) => b.paid).toList();
    List<Bill> sorted(List<Bill> l) {
      final active = Reminders.prioritized(l, today);
      final rest = l.where((b) => !active.contains(b)).toList()..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      return [...active, ...rest];
    }

    final notifyNow = all.where((b) => Reminders.notifyToday(b, today)).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Contas e avisos')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (all.isEmpty)
                  AppCard(
                    padding: const EdgeInsets.all(Space.xl),
                    child: Column(
                      children: [
                        const Mascot(mood: MascotMood.calm, size: 100),
                        const SizedBox(height: Space.m),
                        Text('Nenhuma conta por aqui', style: ts(20, weight: FontWeight.w800, display: true)),
                        const SizedBox(height: Space.s),
                        Text(
                          'Conecte seus bancos e eu aviso das faturas, parcelas e boletos antes de vencer, '
                          'com mais antecedência quando o valor é maior.',
                          textAlign: TextAlign.center,
                          style: ts(15, color: C.ink2, height: 1.45),
                        ),
                        const SizedBox(height: Space.l),
                        FilledButton.icon(
                          onPressed: () => Navigator.of(context)
                              .push(MaterialPageRoute<void>(builder: (_) => const OpenFinanceScreen())),
                          icon: const Icon(PhosphorIconsRegular.bank),
                          label: const Text('Conectar meus bancos'),
                        ),
                      ],
                    ),
                  )
                else ...[
                  FadeSlideIn(
                    child: Row(
                      children: [
                        Expanded(child: _Counter(n: overdue.length, label: 'Atrasadas', color: C.erro)),
                        const SizedBox(width: Space.s),
                        Expanded(child: _Counter(n: dueToday.length, label: 'Vencem hoje', color: C.bolso)),
                        const SizedBox(width: Space.s),
                        Expanded(child: _Counter(n: soon.length, label: 'Próximas', color: C.cofre)),
                      ],
                    ),
                  ),
                  if (notifyNow > 0) ...[
                    const SizedBox(height: Space.m),
                    AppCard(
                      color: C.ipeSoft,
                      child: Row(
                        children: [
                          const Icon(PhosphorIconsRegular.bellRinging),
                          const SizedBox(width: Space.m),
                          Expanded(
                            child: Text(
                              '$notifyNow ${notifyNow == 1 ? 'aviso disparado' : 'avisos disparados'} hoje pela regra de lembretes.',
                              style: ts(14.5, weight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  for (final (title, list) in [
                    ('Atrasadas', sorted(overdue)),
                    ('Vencem hoje', sorted(dueToday)),
                    ('Próximas', sorted(soon)),
                    ('Pagas', paid),
                  ])
                    if (list.isNotEmpty) ...[
                      SectionHeader(title),
                      AppCard(
                        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
                        child: Column(
                          children: [
                            for (final (i, b) in list.indexed) ...[
                              if (i > 0) Divider(height: 1, color: C.line.withValues(alpha: 0.6)),
                              BillTile(bill: b, today: today),
                            ],
                          ],
                        ),
                      ),
                    ],
                ],
                const SectionHeader('Como a gente avisa'),
                AppCard(
                  child: Column(
                    children: [
                      for (final (icon, text) in const [
                        (PhosphorIconsDuotone.coins, 'R\$ 1.000 ou mais: 30 dias, 7, 3 e 1 dia antes, e no dia.'),
                        (PhosphorIconsDuotone.wallet, 'De R\$ 200 a R\$ 999: 7, 3 e 1 dia antes, e no dia.'),
                        (PhosphorIconsDuotone.receipt, 'Abaixo de R\$ 200: 3 e 1 dia antes, e no dia.'),
                        (PhosphorIconsDuotone.warningCircle, 'Atrasou: com 1, 3, 7, 15 e 30 dias, e depois todo mês.'),
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              IconBubble(icon, color: C.mata, background: C.mataSoft, size: 34, iconSize: 18),
                              const SizedBox(width: Space.m),
                              Expanded(child: Text(text, style: ts(14, height: 1.35))),
                            ],
                          ),
                        ),
                    ],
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

class _Counter extends StatelessWidget {
  const _Counter({required this.n, required this.label, required this.color});

  final int n;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Space.m),
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: n > 0 ? color.withValues(alpha: 0.6) : C.line),
      ),
      child: Column(
        children: [
          Text('$n', style: ts(26, weight: FontWeight.w800, display: true, color: n > 0 ? color : C.ink3)),
          Text(label, textAlign: TextAlign.center, style: ts(12.5, color: C.ink2, weight: FontWeight.w600)),
        ],
      ),
    );
  }
}
