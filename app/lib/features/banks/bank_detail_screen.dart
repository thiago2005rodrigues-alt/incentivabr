import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/open_finance.dart';
import '../../domain/reminders.dart';
import '../../theme/phosphor.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/finance_charts.dart';
import 'bank_widgets.dart';
import 'cards_section.dart';

/// Painel de um banco conectado: saldo, velas do saldo diário (na cor do
/// banco), entrou/saiu/agendado, contas, empréstimos e movimentações.
class BankDetailScreen extends StatefulWidget {
  const BankDetailScreen({super.key, required this.bankId});

  final String bankId;

  @override
  State<BankDetailScreen> createState() => _BankDetailScreenState();
}

class _BankDetailScreenState extends State<BankDetailScreen> {
  int _days = 30;
  BankTxKind? _filter;

  Future<void> _disconnect(LinkedBank lb) async {
    final state = AppScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Desconectar ${lb.bank.name}?', style: ts(20, weight: FontWeight.w800, display: true)),
        content: Text(
          'O consentimento é cancelado e os dados desse banco são apagados do Incentiva BR. '
          'Você pode conectar de novo quando quiser.',
          style: ts(15, color: C.ink2, height: 1.45),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Manter')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Desconectar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    state.disconnectBank(lb.bank.id);
    messenger.showSnackBar(SnackBar(content: Text('${lb.bank.name} desconectado.')));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final lb = state.linked(widget.bankId);
    if (lb == null) return Scaffold(appBar: AppBar());
    final color = lb.bank.colorOn(C.palette.dark);
    final today = DateTime(state.now.year, state.now.month, state.now.day);
    final since = today.subtract(Duration(days: _days));
    final candles = lb.candles.sublist(lb.candles.length - _days - 1);
    final change = candles.last.close - candles.first.open;
    final bills = Reminders.prioritized(lb.bills, state.now);
    final paid = lb.bills.where((b) => b.paid).toList();
    final txs = lb.transactions
        .where((t) => _filter == null || t.kind == _filter)
        .where((t) => t.kind == BankTxKind.scheduled || !t.date.isBefore(since))
        .take(40)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(lb.bank.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (lb.demo) const Padding(padding: EdgeInsets.only(bottom: Space.m), child: DemoBanner()),
                FadeSlideIn(
                  child: AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(Space.xl),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.black, 0.25)!]),
                          ),
                          child: Row(
                            children: [
                              BankAvatar(bank: lb.bank, size: 46),
                              const SizedBox(width: Space.m),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Saldo em conta', style: ts(13, color: Colors.white.withValues(alpha: 0.85))),
                                    Text(
                                      state.money(lb.balanceCents),
                                      style: ts(28, weight: FontWeight.w800, display: true, tabular: true, color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(Space.l),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(child: Text('Saldo dia a dia', style: ts(16, weight: FontWeight.w700))),
                                  Text(
                                    '${change >= 0 ? '+' : '−'}${state.money(change.abs())}',
                                    style: ts(14, weight: FontWeight.w700, color: change >= 0 ? C.mata : C.erro),
                                  ),
                                ],
                              ),
                              const SizedBox(height: Space.m),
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
                              const SizedBox(height: Space.m),
                              CandleChart(
                                key: ValueKey(_days),
                                candles: candles,
                                color: color,
                                hideValues: state.hideValues,
                              ),
                              const SizedBox(height: Space.s),
                              Text('Vela cheia: o saldo subiu no dia. Vela vazada: desceu. Toque numa vela para ver o dia.',
                                  style: ts(12, color: C.ink3)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Space.m),
                Row(
                  children: [
                    Expanded(
                      child: FlowTile(label: 'Entrou', cents: lb.sumSince(BankTxKind.income, since), kind: BankTxKind.income),
                    ),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: FlowTile(label: 'Saiu', cents: lb.sumSince(BankTxKind.expense, since), kind: BankTxKind.expense),
                    ),
                    const SizedBox(width: Space.s),
                    Expanded(child: FlowTile(label: 'Agendado', cents: lb.scheduledCents, kind: BankTxKind.scheduled)),
                  ],
                ),
                if (lb.cards.isNotEmpty) ...[
                  SectionHeader(lb.cards.length == 1 ? 'Cartão' : 'Cartões'),
                  CardsSection(cards: lb.cards),
                ],
                if (bills.isNotEmpty || paid.isNotEmpty) ...[
                  const SectionHeader('Contas deste banco'),
                  AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
                    child: Column(
                      children: [
                        for (final (i, b) in [...bills, ...lb.bills.where((x) => !x.paid && !bills.contains(x)), ...paid].indexed) ...[
                          if (i > 0) Divider(height: 1, color: C.line.withValues(alpha: 0.6)),
                          BillTile(bill: b, today: state.now),
                        ],
                      ],
                    ),
                  ),
                ],
                if (lb.loans.isNotEmpty) ...[
                  const SectionHeader('Empréstimos'),
                  AppCard(child: Column(children: [for (final l in lb.loans) LoanRow(loan: l)])),
                ],
                const SectionHeader('Movimentações'),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (label, kind) in const [
                        ('Todas', null),
                        ('Entrou', BankTxKind.income),
                        ('Saiu', BankTxKind.expense),
                        ('Agendado', BankTxKind.scheduled),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: Space.s),
                          child: ChoiceChip(
                            label: Text(label),
                            selected: _filter == kind,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _filter = kind),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.s),
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
                  child: txs.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(Space.l),
                          child: Text('Nada nesse filtro.', style: ts(14, color: C.ink3)),
                        )
                      : Column(
                          children: [
                            for (final (i, t) in txs.indexed) ...[
                              if (i > 0) Divider(height: 1, color: C.line.withValues(alpha: 0.6)),
                              BankTxRow(tx: t),
                            ],
                          ],
                        ),
                ),
                const SectionHeader('Conexão'),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(PhosphorIconsRegular.shieldCheck, color: C.mata, size: 20),
                          const SizedBox(width: Space.s),
                          Expanded(
                            child: Text(
                              'Consentimento válido até ${shortDate(lb.consentUntil)} de ${lb.consentUntil.year}',
                              style: ts(14.5, weight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.s),
                      Text(
                        'Compartilhamento pelo Open Finance. O Incentiva BR só lê os dados; não movimenta dinheiro nesse banco.',
                        style: ts(13, color: C.ink3, height: 1.4),
                      ),
                      const SizedBox(height: Space.m),
                      OutlinedButton.icon(
                        onPressed: () => _disconnect(lb),
                        icon: const Icon(PhosphorIconsRegular.linkBreak),
                        label: const Text('Desconectar banco'),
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
