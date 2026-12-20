import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../theme/tokens.dart';
import 'home/home_screen.dart';
import 'invest/invest_screen.dart';
import 'missions/missions_screen.dart';
import 'pix/pix_screen.dart';
import 'profile/profile_screen.dart';

/// Navegação principal: 5 destinos. O menu (na Início) abre todas as áreas.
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
          const MissionsScreen(),
          const PixScreen(),
          const InvestScreen(),
          const ProfileScreen(),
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
            NavigationDestination(
              icon: Icon(PhosphorIconsRegular.user),
              selectedIcon: Icon(PhosphorIconsFill.user),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
