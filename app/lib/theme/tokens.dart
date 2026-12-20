import 'package:flutter/material.dart';

/// Uma paleta completa do app. Todas passam em contraste WCAG AA (4,5:1) para texto
/// (verificado por test/palette_contrast_test.dart).
@immutable
class Palette {
  const Palette({
    required this.id,
    required this.name,
    required this.description,
    required this.dark,
    required this.bg,
    required this.surface,
    required this.line,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.mata,
    required this.mataSoft,
    required this.ipe,
    required this.ipeSoft,
    required this.cofre,
    required this.cofreSoft,
    required this.mente,
    required this.menteSoft,
    required this.bolso,
    required this.bolsoSoft,
    required this.erro,
    required this.onPrimary,
  });

  final String id;
  final String name;
  final String description;
  final bool dark;
  final Color bg;
  final Color surface;
  final Color line;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color mata;
  final Color mataSoft;
  final Color ipe;
  final Color ipeSoft;
  final Color cofre;
  final Color cofreSoft;
  final Color mente;
  final Color menteSoft;
  final Color bolso;
  final Color bolsoSoft;
  final Color erro;
  final Color onPrimary;

  Brightness get brightness => dark ? Brightness.dark : Brightness.light;
}

/// Paletas disponíveis. `mata` é o padrão e `noite` o par escuro.
abstract final class Palettes {
  static const mata = Palette(
    id: 'mata',
    name: 'Mata',
    description: 'Verde claro, o padrão',
    dark: false,
    bg: Color(0xFFF3F5F0),
    surface: Color(0xFFFFFFFF),
    line: Color(0xFFDCE3DC),
    ink: Color(0xFF10231C),
    ink2: Color(0xFF3E5249),
    ink3: Color(0xFF566860),
    mata: Color(0xFF0F5A43),
    mataSoft: Color(0xFFDDEFE6),
    ipe: Color(0xFFF4B000),
    ipeSoft: Color(0xFFFFF1C7),
    cofre: Color(0xFF24457A),
    cofreSoft: Color(0xFFE2E9F5),
    mente: Color(0xFF5B45A8),
    menteSoft: Color(0xFFECE8F8),
    bolso: Color(0xFF7A4A00),
    bolsoSoft: Color(0xFFFBEBD2),
    erro: Color(0xFFB3261E),
    onPrimary: Color(0xFFFFFFFF),
  );

  static const noite = Palette(
    id: 'noite',
    name: 'Noite',
    description: 'Escuro, confortável para a noite',
    dark: true,
    bg: Color(0xFF0D1411),
    surface: Color(0xFF16211C),
    line: Color(0xFF2A3A33),
    ink: Color(0xFFEAF2ED),
    ink2: Color(0xFFB9C9C0),
    ink3: Color(0xFF93A69C),
    mata: Color(0xFF5FD3A0),
    mataSoft: Color(0xFF1B3B2F),
    ipe: Color(0xFFF4B000),
    ipeSoft: Color(0xFF3A3012),
    cofre: Color(0xFF8FB4F2),
    cofreSoft: Color(0xFF1C2B45),
    mente: Color(0xFFB7A6F5),
    menteSoft: Color(0xFF2C2550),
    bolso: Color(0xFFF2B35C),
    bolsoSoft: Color(0xFF3B2A10),
    erro: Color(0xFFFF8A80),
    onPrimary: Color(0xFF06231A),
  );

  static const oceano = Palette(
    id: 'oceano',
    name: 'Oceano',
    description: 'Azul claro e calmo',
    dark: false,
    bg: Color(0xFFF0F5F9),
    surface: Color(0xFFFFFFFF),
    line: Color(0xFFD5E0EA),
    ink: Color(0xFF0E2233),
    ink2: Color(0xFF3A5164),
    ink3: Color(0xFF54687A),
    mata: Color(0xFF0B5C8A),
    mataSoft: Color(0xFFDAEBF6),
    ipe: Color(0xFFF4B000),
    ipeSoft: Color(0xFFFFF1C7),
    cofre: Color(0xFF1F3F7A),
    cofreSoft: Color(0xFFE2E9F5),
    mente: Color(0xFF5B45A8),
    menteSoft: Color(0xFFECE8F8),
    bolso: Color(0xFF7A4A00),
    bolsoSoft: Color(0xFFFBEBD2),
    erro: Color(0xFFB3261E),
    onPrimary: Color(0xFFFFFFFF),
  );

  static const porDoSol = Palette(
    id: 'por_do_sol',
    name: 'Pôr do sol',
    description: 'Tons quentes e acolhedores',
    dark: false,
    bg: Color(0xFFFAF4EE),
    surface: Color(0xFFFFFFFF),
    line: Color(0xFFEADFD3),
    ink: Color(0xFF2A1A12),
    ink2: Color(0xFF5A4338),
    ink3: Color(0xFF6E5A4E),
    mata: Color(0xFFA33F0C),
    mataSoft: Color(0xFFFADFCF),
    ipe: Color(0xFFF4B000),
    ipeSoft: Color(0xFFFFF1C7),
    cofre: Color(0xFF24457A),
    cofreSoft: Color(0xFFE2E9F5),
    mente: Color(0xFF5B45A8),
    menteSoft: Color(0xFFECE8F8),
    bolso: Color(0xFF7A4A00),
    bolsoSoft: Color(0xFFFBEBD2),
    erro: Color(0xFFB3261E),
    onPrimary: Color(0xFFFFFFFF),
  );

  static const contraste = Palette(
    id: 'contraste',
    name: 'Alto contraste',
    description: 'Máxima legibilidade',
    dark: false,
    bg: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    line: Color(0xFF1A1A1A),
    ink: Color(0xFF000000),
    ink2: Color(0xFF1A1A1A),
    ink3: Color(0xFF333333),
    mata: Color(0xFF004B34),
    mataSoft: Color(0xFFE3F2EA),
    ipe: Color(0xFFB37A00),
    ipeSoft: Color(0xFFFFF1C7),
    cofre: Color(0xFF12306B),
    cofreSoft: Color(0xFFE6ECF7),
    mente: Color(0xFF3F2A8C),
    menteSoft: Color(0xFFEEEAFA),
    bolso: Color(0xFF5C3700),
    bolsoSoft: Color(0xFFFBEBD2),
    erro: Color(0xFF8F0F08),
    onPrimary: Color(0xFFFFFFFF),
  );

  static const all = <Palette>[mata, noite, oceano, porDoSol, contraste];

  static Palette byId(String id) => all.firstWhere((p) => p.id == id, orElse: () => mata);
}

/// Tokens de cor do app. Leem a paleta ativa, então mudam quando o tema muda.
/// Por isso não são `const`: widgets que usam `C.` não podem ser `const`.
abstract final class C {
  static Palette _p = Palettes.mata;

  static Palette get palette => _p;
  static void use(Palette p) => _p = p;

  /// Cor de texto legível sobre [background] (claro sobre escuro e vice-versa).
  static Color on(Color background) =>
      background.computeLuminance() > 0.4 ? const Color(0xFF0A1410) : const Color(0xFFFFFFFF);

  static Color get bg => _p.bg;
  static Color get surface => _p.surface;
  static Color get line => _p.line;
  static Color get ink => _p.ink;
  static Color get ink2 => _p.ink2;
  static Color get ink3 => _p.ink3;
  static Color get mata => _p.mata;
  static Color get mataSoft => _p.mataSoft;
  static Color get ipe => _p.ipe;
  static Color get ipeSoft => _p.ipeSoft;
  static Color get cofre => _p.cofre;
  static Color get cofreSoft => _p.cofreSoft;
  static Color get mente => _p.mente;
  static Color get menteSoft => _p.menteSoft;
  static Color get bolso => _p.bolso;
  static Color get bolsoSoft => _p.bolsoSoft;
  static Color get erro => _p.erro;
  static Color get onPrimary => _p.onPrimary;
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
  Color? color,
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
    color: color ?? C.ink,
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
