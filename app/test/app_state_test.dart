import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/data/app_state.dart';
import 'package:incentiva_br/data/models.dart';

void main() {
  group('Conta nova', () {
    test('começa só com os R\$ 500 do primeiro depósito', () {
      final s = AppState();
      expect(s.balanceCents, 50000);
      expect(s.missions, isEmpty);
      expect(s.investments, isEmpty);
      expect(s.avoided, isEmpty);
      expect(s.transactions, hasLength(1));
      expect(s.transactions.first.amountCents, 50000);
      expect(s.investedTotalCents, 0);
      expect(s.lockedTotalCents, 0);
      expect(s.netWorthCents, 50000);
    });

    test('dá para investir e criar missão a partir da conta nova', () {
      final s = AppState();
      expect(s.invest('reserva', 10000), isTrue);
      expect(s.balanceCents, 40000);
      expect(s.investStreakMonths, 1);
      expect(s.invest('reserva', 1000), isTrue);
      expect(s.investStreakMonths, 1);
      expect(s.redeem('reserva', 1000), isTrue);
      final m = s.createMission(
        template: AppState.templates.first,
        lockedCents: 20000,
        baseCents: 500,
        stepCents: 200,
        capCents: 2500,
      );
      expect(s.balanceCents, 20000);
      expect(s.activeMissions, contains(m));
    });
  });

  const carlos = PixContact(name: 'Carlos Lima', key: 'carlos@email.com', bank: 'Nubank');

  group('Pix', () {
    test('não envia acima do saldo nem valor zero', () {
      final s = AppState(demo: true);
      expect(s.sendPix(carlos, 0), isFalse);
      expect(s.sendPix(carlos, s.balanceCents + 1), isFalse);
    });

    test('entre 20h e 6h o limite por Pix é R\$ 1.000', () {
      final s = AppState(demo: true)..balanceCents = 500000;
      final night = DateTime(2026, 12, 20, 22, 30);
      final day = DateTime(2026, 12, 20, 14, 0);
      expect(s.pixError(150000, at: night), isNotNull);
      expect(s.pixError(100000, at: night), isNull);
      expect(s.pixError(150000, at: day), isNull);
      expect(s.sendPix(carlos, 150000, at: night), isFalse);
    });

    test('chave vazia é recusada', () {
      final s = AppState(demo: true);
      expect(s.sendPix(const PixContact(name: 'X', key: '  ', bank: 'B'), 100), isFalse);
    });
  });

  group('Missões', () {
    test('encerrar duas vezes nunca devolve duas vezes', () {
      final s = AppState(demo: true);
      final before = s.balanceCents;
      final first = s.closeMission('m1');
      final second = s.closeMission('m1');
      expect(first, greaterThan(0));
      expect(second, 0);
      expect(s.balanceCents, before + first);
    });

    test('recaída zera a sequência e não tira dinheiro', () {
      final s = AppState(demo: true);
      final m = s.byId('m5');
      final released = m.releasedCents;
      expect(m.streak, greaterThan(0));
      expect(s.registerSlip('m5'), isTrue);
      expect(m.streak, 0);
      expect(m.releasedCents, released);
    });

    test('não dá para travar menos que o mínimo ou mais que o saldo', () {
      final s = AppState(demo: true);
      final t = AppState.templates.first;
      expect(
        () => s.createMission(template: t, lockedCents: 1000, baseCents: 100, stepCents: 0, capCents: 100),
        throwsArgumentError,
      );
      expect(
        () => s.createMission(template: t, lockedCents: s.balanceCents + 100, baseCents: 100, stepCents: 0, capCents: 100),
        throwsArgumentError,
      );
    });
  });

  group('Investimentos', () {
    test('investir tira do saldo e resgatar devolve', () {
      final s = AppState(demo: true);
      final balance = s.balanceCents;
      final total = s.investedTotalCents;
      expect(s.invest('selic', 5000), isTrue);
      expect(s.balanceCents, balance - 5000);
      expect(s.investedTotalCents, total + 5000);
      expect(s.redeem('selic', 5000), isTrue);
      expect(s.balanceCents, balance);
      expect(s.investedTotalCents, total);
    });

    test('respeita o mínimo do produto e o saldo', () {
      final s = AppState(demo: true);
      expect(s.invest('cdb', 5000), isFalse); // mínimo R$ 100
      expect(s.invest('reserva', s.balanceCents + 1), isFalse);
    });

    test('não resgata mais do que tem', () {
      final s = AppState(demo: true);
      final pos = s.investments.first;
      expect(s.redeem(pos.product.id, pos.totalCents + 1), isFalse);
    });
  });

  group('Gastos', () {
    test('gastos por motivo somam só saídas com motivo no período', () {
      final s = AppState(demo: true);
      final m = s.spendByReason(days: 30);
      expect(m[SpendReason.mercado], greaterThan(0));
      expect(m.values.every((v) => v > 0), isTrue);
    });

    test('gasto evitado entra no total', () {
      final s = AppState(demo: true);
      final before = s.avoidedTotalCents;
      s.registerAvoided(SpendReason.apostas, 2000);
      s.registerAvoided(SpendReason.apostas, 0);
      expect(s.avoidedTotalCents, before + 2000);
    });

    test('tema inválido é ignorado', () {
      final s = AppState(demo: true);
      s.setTheme('noite');
      expect(s.themeId, 'noite');
      s.setTheme('<script>');
      expect(s.themeId, 'noite');
    });
  });
}
