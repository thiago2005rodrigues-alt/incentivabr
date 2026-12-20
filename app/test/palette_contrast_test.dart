import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/theme/tokens.dart';

/// Contraste WCAG 2.x entre duas cores opacas.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final p in Palettes.all) {
    group('Paleta ${p.name}', () {
      test('texto principal e secundário passam AA (4,5:1) no fundo e na superfície', () {
        for (final bg in [p.bg, p.surface]) {
          expect(contrast(p.ink, bg), greaterThanOrEqualTo(4.5));
          expect(contrast(p.ink2, bg), greaterThanOrEqualTo(4.5));
          expect(contrast(p.ink3, bg), greaterThanOrEqualTo(4.5));
        }
      });

      test('cor principal legível como texto e com texto por cima', () {
        expect(contrast(p.mata, p.surface), greaterThanOrEqualTo(4.5));
        expect(contrast(p.onPrimary, p.mata), greaterThanOrEqualTo(4.5));
      });

      test('cores de categoria legíveis sobre o próprio fundo suave', () {
        expect(contrast(p.mata, p.mataSoft), greaterThanOrEqualTo(4.5));
        expect(contrast(p.mente, p.menteSoft), greaterThanOrEqualTo(4.5));
        expect(contrast(p.bolso, p.bolsoSoft), greaterThanOrEqualTo(4.5));
        expect(contrast(p.cofre, p.cofreSoft), greaterThanOrEqualTo(4.5));
        expect(contrast(p.erro, p.surface), greaterThanOrEqualTo(4.5));
      });
    });
  }

  test('byId cai no padrão quando o id não existe', () {
    expect(Palettes.byId('nao-existe').id, 'mata');
  });
}
