import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme/tokens.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../habits/craving_screen.dart';
import '../insights/insights_screen.dart';
import '../missions/new_mission_flow.dart';
import '../pix/pix_screen.dart';
import '../run/run_screen.dart';
import '../statement/statement_screen.dart';
import 'theme_sheet.dart';

/// Índices das abas do [AppShell].
abstract final class Tabs {
  static const home = 0;
  static const missions = 1;
  static const pix = 2;
  static const invest = 3;
  static const profile = 4;
}

class _Item {
  const _Item(this.icon, this.label, this.action);

  final IconData icon;
  final String label;
  final void Function(BuildContext context, ValueChanged<int> goTo) action;
}

void _push(BuildContext context, Widget w) {
  final nav = Navigator.of(context);
  nav.pop();
  nav.push(MaterialPageRoute<void>(builder: (_) => w));
}

void _tab(BuildContext context, ValueChanged<int> goTo, int i) {
  Navigator.of(context).pop();
  goTo(i);
}

final _groups = <(String, List<_Item>)>[
  (
    'Conta',
    [
      _Item(Icons.pix_rounded, 'Pix', (c, g) => _tab(c, g, Tabs.pix)),
      _Item(Icons.qr_code_2_rounded, 'Receber', (c, g) => _push(c, const PixReceiveScreen())),
      _Item(Icons.receipt_long_outlined, 'Extrato', (c, g) => _push(c, const StatementScreen())),
      _Item(Icons.pie_chart_outline_rounded, 'Meus gastos', (c, g) => _push(c, const InsightsScreen())),
    ]
  ),
  (
    'Missões',
    [
      _Item(Icons.flag_outlined, 'Minhas missões', (c, g) => _tab(c, g, Tabs.missions)),
      _Item(Icons.add_task_rounded, 'Nova missão', (c, g) => _push(c, const NewMissionFlow())),
      _Item(Icons.directions_run_rounded, 'Correr agora', (c, g) => _push(c, const RunScreen())),
      _Item(Icons.directions_walk_rounded, 'Caminhar', (c, g) => _push(c, const RunScreen(walk: true))),
    ]
  ),
  (
    'Hábitos e apoio',
    [
      _Item(Icons.sos_rounded, 'A vontade apertou', (c, g) {
        final m = firstActiveHabit(AppScope.of(c));
        _push(c, m == null ? const NewMissionFlow() : CravingScreen(missionId: m.id));
      }),
      _Item(Icons.smoke_free_rounded, 'Parar de fumar', (c, g) {
        final state = AppScope.of(c);
        _push(c, NewMissionFlow(initialTemplate: state.templateByTitle('Um dia sem cigarro')));
      }),
      _Item(Icons.block_rounded, 'Largar apostas', (c, g) {
        final state = AppScope.of(c);
        _push(c, NewMissionFlow(initialTemplate: state.templateByTitle('Semana sem apostas')));
      }),
      _Item(Icons.shield_moon_outlined, 'Gastos evitados', (c, g) => _push(c, const InsightsScreen())),
    ]
  ),
  (
    'Futuro',
    [
      _Item(Icons.trending_up_rounded, 'Investir', (c, g) => _tab(c, g, Tabs.invest)),
      _Item(Icons.calculate_outlined, 'Simulador', (c, g) => _tab(c, g, Tabs.invest)),
    ]
  ),
  (
    'Você',
    [
      _Item(Icons.person_outline_rounded, 'Perfil', (c, g) => _tab(c, g, Tabs.profile)),
      _Item(Icons.palette_outlined, 'Aparência', (c, g) {
        final nav = Navigator.of(c);
        nav.pop();
        showThemeSheet(nav.context);
      }),
    ]
  ),
];

/// Menu com todas as áreas do app, por categoria.
Future<void> showAppMenu(BuildContext context, ValueChanged<int> goTo) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.86,
      maxChildSize: 0.95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
        children: [
          const Row(children: [LogoMark(size: 32), SizedBox(width: Space.s), Wordmark(size: 20)]),
          const SizedBox(height: Space.s),
          for (final (gi, (title, items)) in _groups.indexed) ...[
            Padding(
              padding: const EdgeInsets.only(top: Space.l, bottom: Space.s),
              child: Text(title, style: ts(14, weight: FontWeight.w700, color: C.ink3)),
            ),
            LayoutBuilder(builder: (context, box) {
              final cols = box.maxWidth > 460 ? 4 : 3;
              final w = (box.maxWidth - (cols - 1) * Space.s) / cols;
              return Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                children: [
                  for (final (ii, item) in items.indexed)
                    SizedBox(
                      width: w,
                      child: FadeSlideIn(
                        delay: Duration(milliseconds: 30 * (gi * 4 + ii)),
                        child: _Tile(item: item, goTo: goTo),
                      ),
                    ),
                ],
              );
            }),
          ],
        ],
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.item, required this.goTo});

  final _Item item;
  final ValueChanged<int> goTo;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: C.bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => item.action(context, goTo),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: C.mataSoft, borderRadius: BorderRadius.circular(14)),
                child: Icon(item.icon, color: C.mata),
              ),
              const SizedBox(height: Space.s),
              Text(item.label, textAlign: TextAlign.center, maxLines: 2, style: ts(13, weight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
