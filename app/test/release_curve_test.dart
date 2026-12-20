import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/domain/release_curve.dart';
import 'package:incentiva_br/features/missions/new_mission_flow.dart';

void main() {
  const curve = ReleaseCurve(lockedCents: 50000, baseCents: 500, stepCents: 200, capCents: 2500);

  group('ReleaseCurve', () {
    test('primeira etapa libera a base', () {
      expect(curve.nextRelease(releasedCents: 0, streak: 0), 500);
    });

    test('sequência soma o passo a cada etapa', () {
      expect(curve.preview(count: 4), [500, 700, 900, 1100]);
    });

    test('valor nunca passa do teto', () {
      expect(curve.nextRelease(releasedCents: 0, streak: 50), 2500);
      expect(curve.preview(count: 30).every((v) => v <= 2500), isTrue);
    });

    test('resgatar zera a sequência: próxima etapa volta para a base', () {
      expect(curve.nextRelease(releasedCents: 2100, streak: 0), 500);
    });

    test('soma das liberações fecha exatamente no valor travado', () {
      final all = curve.preview(count: 1000);
      expect(all.fold<int>(0, (a, b) => a + b), 50000);
      expect(all.every((v) => v > 0), isTrue);
    });

    test('última etapa libera só o que falta', () {
      expect(curve.nextRelease(releasedCents: 49900, streak: 20), 100);
      expect(curve.nextRelease(releasedCents: 50000, streak: 3), 0);
    });

    test('continuar termina em menos etapas do que resgatar sempre', () {
      final keep = curve.stagesToFinish(releasedCents: 0, streak: 0);
      final reset = curve.stagesToFinish(releasedCents: 0, streak: 0, keepStreak: false);
      expect(keep, lessThan(reset));
      expect(reset, 100); // R$ 500 / R$ 5
    });
  });

  group('curveFor', () {
    test('R\$ 500 equilibrado: base R\$ 5, passo R\$ 2, teto R\$ 25', () {
      final c = curveFor(50000, Pace.equilibrado);
      expect(c.baseCents, 500);
      expect(c.stepCents, 200);
      expect(c.capCents, 2500);
    });

    test('valor mínimo por etapa é R\$ 1', () {
      final c = curveFor(2000, Pace.calmo);
      expect(c.baseCents, greaterThanOrEqualTo(100));
      expect(c.preview(count: 1000).fold<int>(0, (a, b) => a + b), 2000);
    });
  });
}
