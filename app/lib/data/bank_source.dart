import 'dart:math' as math;

import 'open_finance.dart';

/// De onde vêm os dados de um banco conectado.
///
/// INTEGRAÇÃO (fase 2): implementar [BankSource] com um agregador autorizado
/// no Open Finance (ex.: Pluggy ou Belvo). O fluxo real é:
///   1. criar o consentimento (banco, dados, prazo) e abrir o app do banco;
///   2. receber o retorno com o item/consent id;
///   3. buscar contas, transações, cartões, empréstimos e boletos;
///   4. montar o [LinkedBank] igual ao que o [DemoBankSource] devolve.
/// As telas não mudam: elas só leem [LinkedBank].
abstract class BankSource {
  LinkedBank fetch(BankInfo bank, {required DateTime now, required int consentMonths, String holderName = 'Cliente Incentiva'});
}

/// Dados de demonstração, determinísticos por banco (o mesmo banco gera sempre
/// os mesmos números no mesmo dia). Marcados como demo nas telas.
class DemoBankSource implements BankSource {
  const DemoBankSource();

  static const _days = 90;

  static int _seed(String s) {
    var h = 17;
    for (final c in s.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return h;
  }

  static const _expenses = <(String, String, int, int)>[
    // (título, categoria, mínimo, máximo) em centavos
    ('Mercado', 'Mercado', 4000, 26000),
    ('Padaria', 'Mercado', 900, 3500),
    ('Uber', 'Transporte', 1200, 4800),
    ('Combustível', 'Transporte', 8000, 22000),
    ('iFood', 'Delivery', 2800, 9000),
    ('Farmácia', 'Saúde', 1800, 12000),
    ('Streaming', 'Lazer', 2190, 5590),
    ('Restaurante', 'Lazer', 4500, 16000),
    ('Pix enviado', 'Transferência', 2000, 40000),
    ('Loja online', 'Compras', 5000, 30000),
  ];

  @override
  LinkedBank fetch(BankInfo bank, {required DateTime now, required int consentMonths, String holderName = 'Cliente Incentiva'}) {
    final rnd = math.Random(_seed(bank.id));
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(const Duration(days: _days));

    // Perfil do banco: conta principal (com salário) ou secundária.
    final main = rnd.nextDouble() < 0.5;
    final salary = main ? 280000 + rnd.nextInt(5) * 60000 : 0;
    final monthlyIn = main ? salary : 40000 + rnd.nextInt(8) * 15000;
    var balance = 60000 + rnd.nextInt(30) * 20000;

    final txs = <BankTx>[];
    final candles = <DayCandle>[];

    for (var d = 0; d <= _days; d++) {
      final day = start.add(Duration(days: d));
      final open = balance;
      var high = balance, low = balance;
      final todays = <BankTx>[];

      if (day.day == 5) {
        todays.add(BankTx(
          bankId: bank.id,
          date: day.add(const Duration(hours: 8)),
          title: main ? 'Salário' : 'Pix recebido',
          category: main ? 'Salário' : 'Transferência',
          amountCents: monthlyIn,
          kind: BankTxKind.income,
        ));
      }
      if (!main && rnd.nextDouble() < 0.05) {
        todays.add(BankTx(
          bankId: bank.id,
          date: day.add(const Duration(hours: 14)),
          title: 'Pix recebido',
          category: 'Transferência',
          amountCents: 5000 + rnd.nextInt(20) * 2500,
          kind: BankTxKind.income,
        ));
      }
      // Gastos do dia: média próxima da entrada mensal, com dias mais pesados.
      final n = rnd.nextDouble() < 0.25 ? 0 : 1 + rnd.nextInt(main ? 3 : 2);
      final dailyBudget = monthlyIn / 30 * (0.9 + rnd.nextDouble() * 0.25);
      for (var i = 0; i < n; i++) {
        final e = _expenses[rnd.nextInt(_expenses.length)];
        final raw = e.$3 + rnd.nextInt(e.$4 - e.$3);
        final cents = math.min(raw, (dailyBudget * (0.45 + rnd.nextDouble() * 0.5)).round());
        todays.add(BankTx(
          bankId: bank.id,
          date: day.add(Duration(hours: 10 + i * 3, minutes: rnd.nextInt(59))),
          title: e.$1,
          category: e.$2,
          amountCents: math.max(500, cents),
          kind: BankTxKind.expense,
        ));
      }
      todays.sort((a, b) => a.date.compareTo(b.date));
      for (final t in todays) {
        balance += t.signedCents;
        high = math.max(high, balance);
        low = math.min(low, balance);
      }
      txs.addAll(todays);
      candles.add(DayCandle(day: day, open: open, high: high, low: low, close: balance));
    }

    // Agendamentos: ainda não saíram da conta.
    for (var i = 0; i < 2 + rnd.nextInt(2); i++) {
      txs.add(BankTx(
        bankId: bank.id,
        date: today.add(Duration(days: 2 + rnd.nextInt(14), hours: 9)),
        title: i == 0 ? 'Pix agendado' : 'Boleto agendado',
        category: 'Agendado',
        amountCents: 5000 + rnd.nextInt(30) * 2500,
        kind: BankTxKind.scheduled,
      ));
    }
    txs.sort((a, b) => b.date.compareTo(a.date));

    // Empréstimos.
    final loans = <Loan>[];
    final bills = <Bill>[];
    final loanCount = rnd.nextDouble() < 0.6 ? 1 + rnd.nextInt(2) : 0;
    for (var i = 0; i < loanCount; i++) {
      final total = 12 + rnd.nextInt(4) * 12;
      final left = 1 + rnd.nextInt(total - 1);
      final installment = 18000 + rnd.nextInt(40) * 1500;
      final title = i == 0 ? 'Empréstimo pessoal' : 'Crédito consignado';
      loans.add(Loan(
        bankId: bank.id,
        title: title,
        contractedCents: (installment * total * 0.78).round(),
        outstandingCents: installment * left,
        installmentCents: installment,
        installmentsLeft: left,
        installmentsTotal: total,
        monthlyRate: i == 0 ? 0.029 + rnd.nextInt(30) / 1000 : 0.016 + rnd.nextInt(6) / 1000,
      ));
      bills.add(Bill(
        id: '${bank.id}-loan$i',
        bankId: bank.id,
        title: '$title (${total - left + 1}/$total)',
        amountCents: installment,
        dueDate: today.add(Duration(days: -9 + rnd.nextInt(30))),
        kind: BillKind.loanInstallment,
      ));
    }

    // Cartão de crédito: compras recentes (algumas parceladas) e a fatura atual.
    const shops = <(String, String, int, int)>[
      ('Supermercado', 'Mercado', 6000, 38000),
      ('Posto de gasolina', 'Transporte', 9000, 25000),
      ('iFood', 'Delivery', 3000, 9500),
      ('Farmácia', 'Saúde', 2000, 14000),
      ('Streaming', 'Lazer', 2190, 5590),
      ('Loja de roupas', 'Compras', 9000, 60000),
      ('Eletrônicos', 'Compras', 50000, 320000),
      ('Academia', 'Saúde', 9900, 14900),
    ];
    final cardId = '${bank.id}-cc';
    final purchases = <BankTx>[];
    for (var i = 0; i < 9; i++) {
      final sh = shops[rnd.nextInt(shops.length)];
      final value = sh.$3 + rnd.nextInt(((sh.$4 - sh.$3) / 100).round()) * 100;
      final parcels = value > 40000 ? 2 + rnd.nextInt(9) : 1;
      final n = parcels > 1 ? 1 + rnd.nextInt(parcels) : 1;
      purchases.add(BankTx(
        bankId: bank.id,
        accountId: cardId,
        date: today.subtract(Duration(days: i * 2 + rnd.nextInt(2), hours: rnd.nextInt(12))),
        title: sh.$1,
        category: sh.$2,
        amountCents: (value / parcels).round(),
        kind: BankTxKind.expense,
        installment: parcels > 1 ? '$n/$parcels' : null,
      ));
    }
    final limit = (3 + rnd.nextInt(18)) * 50000;
    final invoice = purchases.fold<int>(0, (s, t) => s + t.amountCents) + rnd.nextInt(20) * 5000;
    final due = today.add(Duration(days: 3 + rnd.nextInt(26)));
    const brands = ['MASTERCARD', 'VISA', 'ELO'];
    const levels = ['Gold', 'Platinum', 'Black', 'Internacional'];
    final card = CardAccount(
      id: cardId,
      bankId: bank.id,
      name: 'Cartão ${bank.label}',
      last4: (1000 + rnd.nextInt(8999)).toString(),
      holderName: holderName,
      brand: brands[rnd.nextInt(brands.length)],
      level: levels[rnd.nextInt(levels.length)],
      limitCents: limit,
      availableCents: (limit - invoice).clamp(0, limit),
      invoiceCents: invoice,
      dueDate: due,
      closeDate: due.subtract(const Duration(days: 7)),
      purchases: purchases,
    );
    bills.add(Bill(
      id: '${bank.id}-card',
      bankId: bank.id,
      title: 'Fatura do cartão ${bank.label}',
      amountCents: invoice,
      dueDate: due,
      kind: BillKind.cardInvoice,
    ));

    // Contas de consumo pagas por este banco (algumas atrasadas, para a central).
    const utilities = <(String, int, int)>[
      ('Conta de luz', 9000, 32000),
      ('Conta de água', 5000, 14000),
      ('Internet', 9990, 15990),
      ('Aluguel', 120000, 260000),
      ('Condomínio', 35000, 90000),
      ('Celular', 4990, 12990),
    ];
    final picks = <int>{rnd.nextInt(utilities.length), rnd.nextInt(utilities.length)};
    var k = 0;
    for (final p in picks) {
      final u = utilities[p];
      bills.add(Bill(
        id: '${bank.id}-util$k',
        bankId: bank.id,
        title: u.$1,
        amountCents: u.$2 + rnd.nextInt(((u.$3 - u.$2) / 100).round()) * 100,
        dueDate: today.add(Duration(days: k == 0 ? -(1 + rnd.nextInt(35)) : 1 + rnd.nextInt(40))),
        kind: BillKind.utility,
      ));
      k++;
    }

    return LinkedBank(
      bank: bank,
      connectedAt: now,
      consentMonths: consentMonths,
      balanceCents: balance,
      transactions: txs,
      loans: loans,
      bills: bills,
      candles: candles,
      cards: [card],
    );
  }
}
