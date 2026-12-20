import 'package:flutter/material.dart';
import '../theme/phosphor.dart';

import '../theme/tokens.dart';
import 'banks/banks_screen.dart';
import 'home/home_screen.dart';
import 'invest/invest_screen.dart';
import 'missions/missions_screen.dart';
import 'pix/pix_screen.dart';

/// Navegação principal: Início, Bancos, Missões, Pix e Investir. O Perfil abre
/// pelo avatar no topo da Início; o menu abre todas as áreas.
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  late int _index = widget.initialIndex;

  void goTo(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(onGoTo: goTo),
          const BanksScreen(),
          const MissionsScreen(),
          const PixScreen(),
          const InvestScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: C.line.withValues(alpha: 0.7)))),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: goTo,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(PhosphorIconsRegular.house),
              selectedIcon: Icon(PhosphorIconsFill.house),
              label: 'Início',
            ),
            NavigationDestination(
              icon: Icon(PhosphorIconsRegular.bank),
              selectedIcon: Icon(PhosphorIconsFill.bank),
              label: 'Bancos',
            ),
            NavigationDestination(
              icon: Icon(PhosphorIconsRegular.flag),
              selectedIcon: Icon(PhosphorIconsFill.flag),
              label: 'Missões',
            ),
            NavigationDestination(
              icon: Icon(PhosphorIconsRegular.pixLogo),
              selectedIcon: Icon(PhosphorIconsFill.pixLogo),
              label: 'Pix',
            ),
            NavigationDestination(
              icon: Icon(PhosphorIconsRegular.chartLineUp),
              selectedIcon: Icon(PhosphorIconsFill.chartLineUp),
              label: 'Investir',
            ),
          ],
        ),
      ),
    );
  }
}
