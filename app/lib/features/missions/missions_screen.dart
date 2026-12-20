import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../domain/money.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import 'mission_detail_screen.dart';
import 'new_mission_flow.dart';

class MissionsScreen extends StatelessWidget {
  const MissionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Missões', style: ts(24, weight: FontWeight.w800, display: true)),
          bottom: TabBar(
            labelStyle: ts(15, weight: FontWeight.w700),
            unselectedLabelStyle: ts(15, weight: FontWeight.w500),
            labelColor: C.mata,
            unselectedLabelColor: C.ink3,
            indicatorColor: C.mata,
            dividerColor: C.line,
            tabs: [
              Tab(text: 'Ativas (${state.activeMissions.length})'),
              Tab(text: 'Concluídas (${state.doneMissions.length})'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: C.mata,
          foregroundColor: Colors.white,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const NewMissionFlow()),
          ),
          icon: const Icon(Icons.add_rounded),
          label: Text('Nova missão', style: ts(15, weight: FontWeight.w700, color: Colors.white)),
        ),
        body: TabBarView(
          children: [
            _MissionList(active: true, header: _Summary(state: state)),
            const _MissionList(active: false),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.l),
      child: AppCard(
        color: C.cofre,
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Seu dinheiro esperando por você', style: ts(14, color: Colors.white.withValues(alpha: 0.85))),
            const SizedBox(height: 4),
            Text(
              state.money(state.lockedTotalCents),
              style: ts(32, weight: FontWeight.w700, display: true, tabular: true, color: Colors.white),
            ),
            const SizedBox(height: Space.m),
            Text(
              'Você já liberou ${state.hideValues ? 'R\$ ••••' : formatBRL(state.releasedAllTimeCents)} cumprindo etapas.',
              style: ts(14, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _MissionList extends StatelessWidget {
  const _MissionList({required this.active, this.header});

  final bool active;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final list = active ? state.activeMissions : state.doneMissions;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, 96),
      children: [
        Constrained(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header != null) header!,
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Space.xxl),
                  child: Text(
                    active ? 'Nenhuma missão ativa. Que tal começar com R\$ 20?' : 'Suas missões concluídas aparecem aqui.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              for (final m in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.m),
                  child: MissionCard(
                    mission: m,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => MissionDetailScreen(missionId: m.id)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
