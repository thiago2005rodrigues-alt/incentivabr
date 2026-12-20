import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/domain/invest_math.dart';
import 'package:incentiva_br/domain/run_math.dart';

void main() {
  group('InvestMath', () {
    test('sem aporte e sem tempo, o valor fica igual', () {
      expect(InvestMath.futureValue(initialCents: 10000, monthlyCents: 0, months: 0, yearlyRate: 0.1), 10000);
    });

    test('10% ao ano por 12 meses rende 10% sobre o inicial', () {
      expect(InvestMath.futureValue(initialCents: 100000, monthlyCents: 0, months: 12, yearlyRate: 0.10), 110000);
    });

    test('taxa zero soma só os aportes', () {
      expect(InvestMath.futureValue(initialCents: 0, monthlyCents: 1000, months: 10, yearlyRate: 0), 10000);
    });

    test('com juros, o total supera o que foi guardado', () {
      final total = InvestMath.futureValue(initialCents: 0, monthlyCents: 20000, months: 120, yearlyRate: 0.10);
      final put = InvestMath.contributed(initialCents: 0, monthlyCents: 20000, months: 120);
      expect(put, 2400000);
      expect(total, greaterThan(put));
    });

    test('a série começa no inicial e cresce', () {
      final s = InvestMath.series(initialCents: 5000, monthlyCents: 1000, months: 24, yearlyRate: 0.1);
      expect(s.length, 25);
      expect(s.first, 5000);
      for (var i = 1; i < s.length; i++) {
        expect(s[i], greaterThan(s[i - 1]));
      }
    });
  });

  group('Corrida', () {
    test('formata ritmo, tempo e distância', () {
      expect(formatPace(358), '5\'58"');
      expect(formatPace(double.nan), '--\'--"');
      expect(formatDuration(1864), '31:04');
      expect(formatDuration(3730), '1:02:10');
      expect(formatDistance(820), '820 m');
      expect(formatDistance(5210), '5,21 km');
    });

    test('o simulador avança, gera parciais e fica perto do ritmo base', () {
      final sim = RunSimulator(seed: 1, basePace: 360);
      sim.advance(1800);
      expect(sim.seconds, 1800);
      expect(sim.meters, inInclusiveRange(4500, 5500));
      expect(sim.splits, isNotEmpty);
      expect(sim.avgPace, inInclusiveRange(330, 390));
      expect(sim.bpm, inInclusiveRange(100, 200));
      expect(sim.points.length, 1800);
    });

    test('é determinístico com a mesma semente', () {
      final a = RunSimulator(seed: 9)..advance(600);
      final b = RunSimulator(seed: 9)..advance(600);
      expect(a.meters, b.meters);
      expect(a.points.last.x, b.points.last.x);
    });
  });
}
