import 'package:flutter/material.dart';

import '../data/models.dart';
import 'tokens.dart';

/// Monta o tema do Material a partir da paleta ativa (`C.palette`).
/// Chame `C.use(palette)` antes.
ThemeData buildTheme([Palette? palette]) {
  final p = palette ?? C.palette;
  final scheme = ColorScheme.fromSeed(
    seedColor: p.mata,
    brightness: p.brightness,
    primary: p.mata,
    onPrimary: p.onPrimary,
    secondary: p.cofre,
    surface: p.surface,
    onSurface: p.ink,
    error: p.erro,
  );

  final textTheme = TextTheme(
    displaySmall: ts(34, weight: FontWeight.w700, display: true, tabular: true, height: 1.1),
    headlineSmall: ts(24, weight: FontWeight.w700, display: true, height: 1.2),
    titleLarge: ts(20, weight: FontWeight.w700, display: true),
    titleMedium: ts(16, weight: FontWeight.w600),
    titleSmall: ts(14, weight: FontWeight.w600),
    bodyLarge: ts(16, height: 1.45),
    bodyMedium: ts(15, color: p.ink2, height: 1.45),
    bodySmall: ts(13, color: p.ink3, height: 1.4),
    labelLarge: ts(15, weight: FontWeight.w600),
    labelMedium: ts(13, weight: FontWeight.w600, color: p.ink2),
  );

  final border = p.id == 'contraste' ? 2.0 : 1.5;

  return ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    fontFamily: F.text,
    textTheme: textTheme,
    // Toda tela nova entra com um zoom suave (respeita "reduzir movimento").
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: ZoomPageTransitionsBuilder(),
      TargetPlatform.macOS: ZoomPageTransitionsBuilder(),
      TargetPlatform.windows: ZoomPageTransitionsBuilder(),
      TargetPlatform.linux: ZoomPageTransitionsBuilder(),
      TargetPlatform.fuchsia: ZoomPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: p.ink,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: ts(18, weight: FontWeight.w700, display: true),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.mata,
        foregroundColor: p.onPrimary,
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: ts(16, weight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.ink,
        minimumSize: const Size(48, 52),
        side: BorderSide(color: p.line, width: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: ts(16, weight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.mata,
        minimumSize: const Size(48, 48),
        textStyle: ts(15, weight: FontWeight.w600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: p.mataSoft,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => ts(12.5,
            weight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? p.mata : p.ink3),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(color: states.contains(WidgetState.selected) ? p.mata : p.ink3),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.mata, width: 2),
      ),
      labelStyle: ts(15, color: p.ink2),
    ),
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.dark ? p.surface : p.ink,
      contentTextStyle: ts(15, color: p.dark ? p.ink : p.bg),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.onPrimary : p.ink3),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.mata : p.line),
    ),
  );
}

extension CategoryColors on MissionCategory {
  Color get color => switch (this) {
        MissionCategory.corpo => C.mata,
        MissionCategory.mente => C.mente,
        MissionCategory.bolso => C.bolso,
        MissionCategory.habito => C.cofre,
      };

  Color get soft => switch (this) {
        MissionCategory.corpo => C.mataSoft,
        MissionCategory.mente => C.menteSoft,
        MissionCategory.bolso => C.bolsoSoft,
        MissionCategory.habito => C.cofreSoft,
      };
}

extension SpendReasonColors on SpendReason {
  /// Cor de gráfico. Os hábitos que a pessoa quer largar ficam em tons quentes.
  Color get color => switch (this) {
        SpendReason.mercado => C.mata,
        SpendReason.contas => C.cofre,
        SpendReason.saude => C.mente,
        SpendReason.transporte => const Color(0xFF3B8EA5),
        SpendReason.educacao => const Color(0xFF6C8EBF),
        SpendReason.lazer => C.ipe,
        SpendReason.delivery => const Color(0xFFE07A1F),
        SpendReason.cigarro => const Color(0xFFD64545),
        SpendReason.apostas => const Color(0xFFB83280),
        SpendReason.bebida => const Color(0xFF8E44AD),
        SpendReason.impulso => const Color(0xFFF08C00),
        SpendReason.outro => C.ink3,
      };

  /// Gasto ligado a um hábito que a pessoa quer largar.
  bool get isHabit => switch (this) {
        SpendReason.cigarro || SpendReason.apostas || SpendReason.bebida || SpendReason.delivery || SpendReason.impulso => true,
        _ => false,
      };
}
