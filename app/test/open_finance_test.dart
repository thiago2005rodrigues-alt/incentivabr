import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/data/app_state.dart';
import 'package:incentiva_br/data/open_finance.dart';
import 'package:incentiva_br/domain/reminders.dart';

void main() {
  final now = DateTime(2026, 12, 20, 10);

  test('cores dos bancos seguem a identidade de cada um', () {
    expect(BankInfo.byId('nubank').color, const Color(0xFF820AD1));
    expect(BankInfo.byId('bb').color, const Color(0xFFF2B700));
    expect(BankInfo.byId('santander').color, const Color(0xFFEC0000));
    expect(BankInfo.byId('bradesco').color, const Color(0xFFF2776B));
    expect(BankInfo.all.map((b) => b.id).toSet(), hasLength(BankInfo.all.length));
  });

  test('conectar banco traz saldo, movimentações, velas e contas', () {
    final s = AppState(now: now);
    expect(s.connectBank('nubank', consentMonths: 6), isTrue);
    expect(s.connectBank('nubank'), isFalse, reason: 'não conecta duas vezes');
    final lb = s.linked('nubank')!;
    expect(lb.candles.length, greaterThanOrEqualTo(91));
    expect(lb.candles.last.close, lb.balanceCents);
    expect(lb.transactions, isNotEmpty);
    expect(lb.bills, isNotEmpty);
    expect(lb.consentUntil, DateTime(2027, 6, 20));
    expect(s.consolidatedBalanceCents, s.balanceCents + lb.balanceCents);
    for (final c in lb.candles) {
      expect(c.high, greaterThanOrEqualTo(c.open));
      expect(c.high, greaterThanOrEqualTo(c.close));
      expect(c.low, lessThanOrEqualTo(c.open));
      expect(c.low, lessThanOrEqualTo(c.close));
    }
  });

  test('dados de demonstração são estáveis (mesmo banco, mesmos números)', () {
    final a = AppState(now: now)..connectBank('santander');
    final b = AppState(now: now)..connectBank('santander');
    expect(a.linked('santander')!.balanceCents, b.linked('santander')!.balanceCents);
  });

  test('consentimento fora de 1 a 12 meses é recusado', () {
    final s = AppState(now: now);
    expect(s.connectBank('bb', consentMonths: 0), isFalse);
    expect(s.connectBank('bb', consentMonths: 13), isFalse);
    expect(s.connectBank('incentiva'), isFalse);
  });

  test('alertas juntam todos os bancos por prioridade', () {
    final s = AppState(now: now);
    for (final id in ['nubank', 'bb', 'santander', 'bradesco']) {
      s.connectBank(id);
    }
    final alerts = s.alerts;
    expect(alerts, isNotEmpty);
    for (var i = 1; i < alerts.length; i++) {
      final a = Reminders.daysUntil(alerts[i - 1], now), b = Reminders.daysUntil(alerts[i], now);
      final ga = a < 0 ? 0 : (a == 0 ? 1 : 2), gb = b < 0 ? 0 : (b == 0 ? 1 : 2);
      expect(ga <= gb, isTrue);
    }
  });

  test('pagar conta com o saldo debita e para os avisos', () {
    final s = AppState(now: now)..connectBank('nubank');
    final bill = s.allBills.where((b) => !b.paid && b.amountCents <= s.balanceCents).firstOrNull;
    if (bill == null) return;
    final before = s.balanceCents;
    expect(s.payBill(bill.id, fromBalance: true), isTrue);
    expect(s.balanceCents, before - bill.amountCents);
    expect(bill.paid, isTrue);
    expect(Reminders.notifyToday(bill, now), isFalse);
    expect(s.payBill(bill.id), isFalse, reason: 'não paga duas vezes');
  });

  test('não paga com saldo insuficiente', () {
    final s = AppState(now: now)..connectBank('nubank');
    s.balanceCents = 0;
    final bill = s.allBills.firstWhere((b) => !b.paid);
    expect(s.payBill(bill.id, fromBalance: true), isFalse);
    expect(bill.paid, isFalse);
  });

  test('desconectar apaga os dados do banco', () {
    final s = AppState(now: now)..connectBank('bb');
    s.disconnectBank('bb');
    expect(s.isLinked('bb'), isFalse);
    expect(s.allBills, isEmpty);
  });

  test('saldo diário da conta Incentiva termina no saldo atual', () {
    final s = AppState(now: now);
    final v = s.incentivaDailyBalances(30);
    expect(v, hasLength(31));
    expect(v.last, s.balanceCents);
  });

  test('cada banco conectado traz um cartão com o titular e números coerentes', () {
    final s = AppState(now: now)..connectBank('nubank');
    final card = s.allCards.single;
    expect(card.bankId, 'nubank');
    expect(card.holderName, 'Visitante');
    expect(card.last4, hasLength(4));
    expect(card.availableCents, lessThanOrEqualTo(card.limitCents));
    expect(card.purchases, isNotEmpty);
    expect(s.allBills.any((b) => b.kind == BillKind.cardInvoice && b.amountCents == card.invoiceCents), isTrue);
    s.setCardShown(card.id, false);
    expect(s.shownCards, isEmpty);
    s.setCardShown(card.id, true);
    expect(s.shownCards, hasLength(1));
  });

  test('categorias e descrições do Open Finance em português', () {
    expect(Categories.pt('Groceries'), 'Mercado');
    expect(Categories.pt('Same person transfer'), 'Entre suas contas');
    expect(Categories.pt(null), 'Outros');
    expect(Categories.pt('Algo novo'), 'Algo novo');
    expect(Categories.description('Pix enviado|POSTO LINHA VERDE LTDA'), 'Pix enviado · Posto Linha Verde Ltda');
    expect(Categories.description('Apple.Com/Bill'), 'Apple.Com/Bill');
  });
}
