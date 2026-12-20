import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/app_state.dart';
import '../../theme/tokens.dart';

/// Escolha de tema, com prévia de cada paleta.
Future<void> showThemeSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _ThemeSheet(),
  );
}

class _ThemeSheet extends StatelessWidget {
  const _ThemeSheet();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Aparência', style: ts(24, weight: FontWeight.w800, display: true)),
            const SizedBox(height: Space.xs),
            Text('Todos os temas passam no teste de contraste para leitura fácil.', style: ts(14, color: C.ink3)),
            const SizedBox(height: Space.l),
            _ThemeOption(
              id: 'auto',
              name: 'Automático',
              description: 'Segue o claro ou escuro do seu celular',
              swatch: const [Color(0xFF0F5A43), Color(0xFF0D1411), Color(0xFFF4B000)],
              selected: state.themeId == 'auto',
            ),
            for (final p in Palettes.all)
              _ThemeOption(
                id: p.id,
                name: p.name,
                description: p.description,
                swatch: [p.mata, p.bg, p.ipe],
                selected: state.themeId == p.id,
              ),
          ],
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.id,
    required this.name,
    required this.description,
    required this.swatch,
    required this.selected,
  });

  final String id;
  final String name;
  final String description;
  final List<Color> swatch;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? C.mataSoft : C.surface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => AppScope.of(context).setTheme(id),
            child: Container(
              padding: const EdgeInsets.all(Space.m),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: selected ? C.mata : C.line, width: selected ? 2 : 1),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    height: 40,
                    child: Stack(
                      children: [
                        for (final (i, c) in swatch.indexed)
                          Positioned(
                            left: i * 18.0,
                            child: Container(
                              width: 28,
                              height: 40,
                              decoration: BoxDecoration(
                                color: c,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: C.line),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: ts(15.5, weight: FontWeight.w700)),
                        Text(description, style: ts(13, color: C.ink3)),
                      ],
                    ),
                  ),
                  if (selected) Icon(PhosphorIconsRegular.checkCircle, color: C.mata),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
