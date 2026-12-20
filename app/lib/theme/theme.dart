import 'package:flutter/material.dart';

import '../data/models.dart';
import 'tokens.dart';

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: C.mata,
    primary: C.mata,
    onPrimary: Colors.white,
    secondary: C.cofre,
    surface: C.surface,
    onSurface: C.ink,
    error: C.erro,
  );

  final textTheme = TextTheme(
    displaySmall: ts(34, weight: FontWeight.w700, display: true, tabular: true, height: 1.1),
    headlineSmall: ts(24, weight: FontWeight.w700, display: true, height: 1.2),
    titleLarge: ts(20, weight: FontWeight.w700, display: true),
    titleMedium: ts(16, weight: FontWeight.w600),
    titleSmall: ts(14, weight: FontWeight.w600),
    bodyLarge: ts(16, height: 1.45),
    bodyMedium: ts(15, color: C.ink2, height: 1.45),
    bodySmall: ts(13, color: C.ink3, height: 1.4),
    labelLarge: ts(15, weight: FontWeight.w600),
    labelMedium: ts(13, weight: FontWeight.w600, color: C.ink2),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.bg,
    fontFamily: F.text,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: C.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: C.ink,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: ts(18, weight: FontWeight.w700, display: true),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.mata,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: ts(16, weight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: C.ink,
        minimumSize: const Size(48, 52),
        side: const BorderSide(color: C.line, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: ts(16, weight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: C.mata,
        minimumSize: const Size(48, 48),
        textStyle: ts(15, weight: FontWeight.w600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: C.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: C.mataSoft,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => ts(12.5,
            weight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? C.mata : C.ink3),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(color: states.contains(WidgetState.selected) ? C.mata : C.ink3),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: C.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: C.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: C.mata, width: 2),
      ),
      labelStyle: ts(15, color: C.ink2),
    ),
    dividerTheme: const DividerThemeData(color: C.line, thickness: 1, space: 1),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: C.surface,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.ink,
      contentTextStyle: ts(15, color: Colors.white),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : C.ink3),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? C.mata : C.line),
    ),
  );
}

extension CategoryColors on MissionCategory {
  Color get color => switch (this) {
        MissionCategory.corpo => C.mata,
        MissionCategory.mente => C.mente,
        MissionCategory.bolso => C.bolso,
      };

  Color get soft => switch (this) {
        MissionCategory.corpo => C.mataSoft,
        MissionCategory.mente => C.menteSoft,
        MissionCategory.bolso => C.bolsoSoft,
      };
}
