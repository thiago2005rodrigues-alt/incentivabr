import 'package:flutter/material.dart';

/// Tokens do sistema visual (skill design-incentivabr).
abstract final class C {
  static const bg = Color(0xFFF3F5F0);
  static const surface = Color(0xFFFFFFFF);
  static const line = Color(0xFFDCE3DC);
  static const ink = Color(0xFF10231C);
  static const ink2 = Color(0xFF3E5249);
  static const ink3 = Color(0xFF5B6C64);

  static const mata = Color(0xFF0F5A43);
  static const mataSoft = Color(0xFFDDEFE6);
  static const ipe = Color(0xFFF4B000);
  static const ipeSoft = Color(0xFFFFF1C7);
  static const cofre = Color(0xFF24457A);
  static const cofreSoft = Color(0xFFE2E9F5);
  static const mente = Color(0xFF5B45A8);
  static const menteSoft = Color(0xFFECE8F8);
  static const bolso = Color(0xFF8A5300);
  static const bolsoSoft = Color(0xFFFBEBD2);
  static const erro = Color(0xFFB3261E);
}

/// Família display (números e títulos) e família de texto.
abstract final class F {
  static const display = 'Bricolage';
  static const text = 'Figtree';
}

/// Estilo com fonte variável: aplica peso também como eixo `wght`.
TextStyle ts(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = C.ink,
  bool display = false,
  bool tabular = false,
  double? height,
  double? letterSpacing,
}) {
  return TextStyle(
    fontFamily: display ? F.display : F.text,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', (FontWeight.values.indexOf(weight) + 1) * 100.0)],
    fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class Radii {
  static const card = 20.0;
  static const chip = 12.0;
}
