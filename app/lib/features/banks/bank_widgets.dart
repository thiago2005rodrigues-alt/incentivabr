import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/open_finance.dart';
import '../../domain/money.dart';
import '../../domain/reminders.dart';
import '../../theme/phosphor.dart';
import '../../theme/tokens.dart';
import '../../widgets/duo_icon.dart';

const _months = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

String shortDate(DateTime d) => '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]}';

/// Círculo com as iniciais na cor do banco (o app não usa logotipos de terceiros).
class BankAvatar extends StatelessWidget {
  const BankAvatar({super.key, required this.bank, this.size = 42});

  final BankInfo bank;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = bank.colorOn(C.palette.dark);
    final onColor = color.computeLuminance() > 0.45 ? const Color(0xFF1A1A1A) : Colors.white;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Text(bank.initials, style: ts(size * 0.34, weight: FontWeight.w800, color: onColor)),
    );
  }
}

class BankChip extends StatelessWidget {
  const BankChip({super.key, required this.bank});

  final BankInfo bank;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.line)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(backgroundColor: bank.colorOn(C.palette.dark), radius: 5),
          const SizedBox(width: 6),
          Text(bank.label, style: ts(13, weight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Aviso de que os dados são de demonstração (antes da integração real).
class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
      decoration: BoxDecoration(color: C.ipeSoft, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(PhosphorIconsRegular.flask, size: 18, color: C.bolso),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(
              'Dados de demonstração. Com a integração Open Finance, aparecem os números reais dos seus bancos.',
              style: ts(12.5, color: C.ink, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bloco "Entrou / Saiu / Agendado".
class FlowTile extends StatelessWidget {
  const FlowTile({super.key, required this.label, required this.cents, required this.kind});

  final String label;
  final int cents;
  final BankTxKind kind;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final (icon, color, bg, hint) = switch (kind) {
      BankTxKind.income => (PhosphorIconsDuotone.arrowDownLeft, C.mata, C.mataSoft, 'na conta'),
      BankTxKind.expense => (PhosphorIconsDuotone.arrowUpRight, C.erro, C.erro.withValues(alpha: 0.12), 'da conta'),
      BankTxKind.scheduled => (PhosphorIconsDuotone.clock, C.cofre, C.cofreSoft, 'ainda não saiu'),
    };
    return Container(
      padding: const EdgeInsets.all(Space.m),
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: C.line.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBubble(icon, color: color, background: bg, size: 32, iconSize: 18),
          const SizedBox(height: Space.s),
          Text(label, style: ts(12.5, color: C.ink3)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(state.money(cents), style: ts(15, weight: FontWeight.w800, tabular: true)),
          ),
          Text(hint, style: ts(11.5, color: color, weight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Selo de urgência: vermelho atrasada, amarelo vence logo, neutro tranquilo.
class UrgencyPill extends StatelessWidget {
  const UrgencyPill({super.key, required this.bill, required this.today, this.showTitle = false});

  final Bill bill;
  final DateTime today;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final u = Reminders.urgency(bill, today);
    final (bg, fg, icon) = switch (u) {
      2 => (C.erro.withValues(alpha: 0.13), C.erro, PhosphorIconsRegular.warningCircle),
      1 => (C.ipeSoft, C.bolso, PhosphorIconsRegular.clock),
      _ => (C.bg, C.ink2, PhosphorIconsRegular.calendarBlank),
    };
    final text = showTitle ? '${bill.title}: ${Reminders.status(bill, today).toLowerCase()}' : Reminders.status(bill, today);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, weight: FontWeight.w700, color: fg)),
          ),
        ],
      ),
    );
  }
}

/// Uma conta a pagar. Toque para pagar ou ver os avisos.
class BillTile extends StatelessWidget {
  const BillTile({super.key, required this.bill, required this.today});

  final Bill bill;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final bank = BankInfo.byId(bill.bankId);
    return InkWell(
      onTap: () => showBillSheet(context, bill),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.m),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 40,
              decoration: BoxDecoration(
                color: switch (Reminders.urgency(bill, today)) { 2 => C.erro, 1 => C.ipe, _ => C.line },
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: Space.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(bill.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(15, weight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      CircleAvatar(radius: 4, backgroundColor: bank.colorOn(C.palette.dark)),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '${bank.label} · ${bill.paid ? 'Paga' : Reminders.status(bill, today)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(12.5, color: Reminders.urgency(bill, today) == 2 ? C.erro : C.ink3, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.s),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(state.money(bill.amountCents), style: ts(15, weight: FontWeight.w800, tabular: true)),
                Text(shortDate(bill.dueDate), style: ts(12, color: C.ink3)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Detalhe de uma conta: quando avisamos e como pagar.
Future<void> showBillSheet(BuildContext context, Bill bill) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) {
      final state = AppScope.of(sheet);
      final today = state.now;
      final bank = BankInfo.byId(bill.bankId);
      final schedule = Reminders.schedule(bill);
      final todayDay = DateTime(today.year, today.month, today.day);
      final next = schedule.where((d) => !d.isBefore(todayDay)).take(4).toList();
      final enough = state.balanceCents >= bill.amountCents;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  BankAvatar(bank: bank, size: 36),
                  const SizedBox(width: Space.s),
                  Expanded(child: Text(bill.title, style: ts(21, weight: FontWeight.w800, display: true))),
                ],
              ),
              const SizedBox(height: Space.s),
              Text('${bill.kind.label} · ${bank.name}', style: ts(14, color: C.ink3)),
              const SizedBox(height: Space.l),
              Text(formatBRL(bill.amountCents), style: ts(34, weight: FontWeight.w800, display: true, tabular: true)),
              const SizedBox(height: Space.s),
              Align(alignment: Alignment.centerLeft, child: UrgencyPill(bill: bill, today: today)),
              const SizedBox(height: Space.l),
              Text('Quando a gente te avisa', style: ts(15, weight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(
                bill.amountCents >= 100000
                    ? 'Contas a partir de R\$ 1.000: 30, 7, 3 e 1 dia antes, e no dia.'
                    : bill.amountCents >= 20000
                        ? 'Contas a partir de R\$ 200: 7, 3 e 1 dia antes, e no dia.'
                        : 'Contas menores: 3 e 1 dia antes, e no dia.',
                style: ts(14, color: C.ink2, height: 1.4),
              ),
              Text('Se atrasar: com 1, 3, 7, 15 e 30 dias, e depois todo mês.', style: ts(14, color: C.ink2, height: 1.4)),
              if (next.isNotEmpty && !bill.paid) ...[
                const SizedBox(height: Space.s),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final d in next)
                      Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: Icon(PhosphorIconsRegular.bell, size: 14, color: C.ink2),
                        label: Text(d == todayDay ? 'Hoje' : shortDate(d)),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: Space.xl),
              if (!bill.paid) ...[
                FilledButton.icon(
                  onPressed: enough
                      ? () {
                          final ok = state.payBill(bill.id, fromBalance: true);
                          final messenger = ScaffoldMessenger.of(context);
                          Navigator.of(sheet).pop();
                          messenger.showSnackBar(SnackBar(
                            content: Text(ok ? '${bill.title} paga com o saldo Incentiva.' : 'Não foi possível pagar agora.'),
                          ));
                        }
                      : null,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  icon: const Icon(PhosphorIconsRegular.wallet),
                  label: Text(enough ? 'Pagar com o saldo Incentiva' : 'Saldo Incentiva insuficiente'),
                ),
                const SizedBox(height: Space.s),
                OutlinedButton(
                  onPressed: () {
                    state.payBill(bill.id);
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.of(sheet).pop();
                    messenger.showSnackBar(SnackBar(content: Text('${bill.title} marcada como paga. Os avisos param.')));
                  },
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  child: Text('Já paguei pelo ${bank.label}'),
                ),
              ] else
                Text('Conta paga. Os avisos foram desligados.', style: ts(15, weight: FontWeight.w600, color: C.mata)),
            ],
          ),
        ),
      );
    },
  );
}

class LoanRow extends StatelessWidget {
  const LoanRow({super.key, required this.loan});

  final Loan loan;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final bank = BankInfo.byId(loan.bankId);
    final rate = (loan.monthlyRate * 100).toStringAsFixed(1).replaceAll('.', ',');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(radius: 5, backgroundColor: bank.colorOn(C.palette.dark)),
              const SizedBox(width: 6),
              Expanded(child: Text('${loan.title} · ${bank.label}', style: ts(14, weight: FontWeight.w700))),
              Text(state.money(loan.outstandingCents), style: ts(14, weight: FontWeight.w800, tabular: true)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: loan.paidFraction,
              minHeight: 6,
              color: bank.colorOn(C.palette.dark),
              backgroundColor: C.line,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${loan.installmentsTotal - loan.installmentsLeft} de ${loan.installmentsTotal} parcelas pagas · '
            '${state.money(loan.installmentCents)}/mês · $rate% a.m.',
            style: ts(12, color: C.ink3),
          ),
        ],
      ),
    );
  }
}

/// Uma movimentação de banco conectado.
class BankTxRow extends StatelessWidget {
  const BankTxRow({super.key, required this.tx});

  final BankTx tx;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final (icon, color, sign) = switch (tx.kind) {
      BankTxKind.income => (PhosphorIconsRegular.arrowDownLeft, C.mata, '+'),
      BankTxKind.expense => (PhosphorIconsRegular.arrowUpRight, C.ink2, '−'),
      BankTxKind.scheduled => (PhosphorIconsRegular.clock, C.cofre, ''),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: C.bg, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tx.title, style: ts(14.5, weight: FontWeight.w600)),
                Text(
                  tx.kind == BankTxKind.scheduled ? 'Agendado para ${shortDate(tx.date)}' : '${tx.category} · ${shortDate(tx.date)}',
                  style: ts(12.5, color: C.ink3),
                ),
              ],
            ),
          ),
          Text(
            '$sign${state.money(tx.amountCents)}',
            style: ts(14.5, weight: FontWeight.w700, tabular: true, color: tx.kind == BankTxKind.income ? C.mata : C.ink),
          ),
        ],
      ),
    );
  }
}
