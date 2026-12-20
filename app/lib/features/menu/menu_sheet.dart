import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme/phosphor.dart';

import '../../theme/tokens.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../insights/insights_screen.dart';
import '../banks/bills_screen.dart';
import '../onboarding/auth_sheets.dart';
import '../open_finance/open_finance_screen.dart';
import '../profile/profile_screen.dart';
import '../pix/pix_screen.dart';
import '../statement/statement_screen.dart';
import 'theme_sheet.dart';

/// Índices das abas do [AppShell].
abstract final class Tabs {
  static const home = 0;
  static const banks = 1;
  static const missions = 2;
  static const pix = 3;
  static const invest = 4;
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
      _Item(PhosphorIconsRegular.pixLogo, 'Pix', (c, g) => _tab(c, g, Tabs.pix)),
      _Item(PhosphorIconsRegular.qrCode, 'Receber', (c, g) => _push(c, const PixReceiveScreen())),
      _Item(PhosphorIconsRegular.receipt, 'Extrato', (c, g) => _push(c, const StatementScreen())),
      _Item(PhosphorIconsRegular.chartPieSlice, 'Meus gastos', (c, g) => _push(c, const InsightsScreen())),
      _Item(PhosphorIconsRegular.bank, 'Seus bancos', (c, g) => _tab(c, g, Tabs.banks)),
      _Item(PhosphorIconsRegular.bellRinging, 'Contas e avisos', (c, g) => _push(c, const BillsScreen())),
      _Item(PhosphorIconsRegular.plusCircle, 'Conectar banco', (c, g) => _push(c, const OpenFinanceScreen())),
    ]
  ),
  (
    'Futuro',
    [
      _Item(PhosphorIconsRegular.trendUp, 'Investir', (c, g) => _tab(c, g, Tabs.invest)),
      _Item(PhosphorIconsRegular.calculator, 'Simulador', (c, g) => _tab(c, g, Tabs.invest)),
    ]
  ),
  (
    'Você',
    [
      _Item(PhosphorIconsRegular.user, 'Perfil', (c, g) => _push(c, const ProfileScreen())),
      _Item(PhosphorIconsRegular.palette, 'Aparência', (c, g) {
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
          const SizedBox(height: Space.xl),
          Builder(builder: (context) {
            final state = AppScope.of(context);
            return OutlinedButton.icon(
              onPressed: () {
                final nav = Navigator.of(context);
                nav.pop();
                confirmSignOut(nav.context);
              },
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              icon: Icon(state.signedIn ? PhosphorIconsRegular.signOut : PhosphorIconsRegular.signIn),
              label: Text(state.signedIn ? 'Sair do Incentiva BR' : 'Entrar ou abrir conta'),
            );
          }),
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
