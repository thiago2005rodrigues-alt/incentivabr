import 'package:flutter/material.dart';
import '../../theme/phosphor.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/money.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/mascot.dart';
import '../habits/craving_screen.dart';
import '../run/run_screen.dart';
import 'mission_detail_screen.dart';
import 'new_mission_flow.dart';

/// A central das missões: o único lugar do app onde elas aparecem.
/// Resumo do dinheiro, atalhos (nova missão, correr, caminhar, SOS),
/// filtro por categoria e a lista de ativas e concluídas.
class MissionsScreen extends StatefulWidget {
  const MissionsScreen({super.key});

  @override
  State<MissionsScreen> createState() => _MissionsScreenState();
}

class _MissionsScreenState extends State<MissionsScreen> {
  MissionCategory? _filter;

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
        body: TabBarView(
          children: [
            _MissionList(
              active: true,
              filter: _filter,
              header: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FadeSlideIn(child: _Summary(state: state)),
                  const SizedBox(height: Space.m),
                  const FadeSlideIn(delay: Duration(milliseconds: 80), child: _Shortcuts()),
                  const SizedBox(height: Space.l),
                  _Filters(selected: _filter, onChanged: (c) => setState(() => _filter = c)),
                  const SizedBox(height: Space.m),
                ],
              ),
            ),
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
    final on = C.on(C.cofre);
    return AppCard(
      color: C.cofre,
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Seu dinheiro esperando por você', style: ts(14, color: on.withValues(alpha: 0.9))),
          const SizedBox(height: 4),
          Text(
            state.money(state.lockedTotalCents),
            style: ts(32, weight: FontWeight.w700, display: true, tabular: true, color: on),
          ),
          const SizedBox(height: Space.m),
          Row(
            children: [
              Expanded(
                child: _SummaryStat(
                  label: 'Liberado para resgatar',
                  value: state.money(state.releasedAvailableCents),
                  color: on,
                ),
              ),
              Expanded(
                child: _SummaryStat(
                  label: 'Já liberado no total',
                  value: state.hideValues ? 'R\$ ••••' : formatBRL(state.releasedAllTimeCents),
                  color: on,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: ts(12.5, color: color.withValues(alpha: 0.8))),
        Text(value, style: ts(16, weight: FontWeight.w800, tabular: true, color: color)),
      ],
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    final habit = firstActiveHabit(state);
    final items = [
      (PhosphorIconsRegular.plus, 'Nova missão', () => push(const NewMissionFlow())),
      (PhosphorIconsRegular.personSimpleRun, 'Correr', () => push(const RunScreen())),
      (PhosphorIconsRegular.personSimpleWalk, 'Caminhar', () => push(const RunScreen(walk: true))),
      (
        PhosphorIconsRegular.lifebuoy,
        'A vontade apertou',
        () => push(habit == null
            ? NewMissionFlow(initialTemplate: state.templateByTitle('Um dia sem cigarro'))
            : CravingScreen(missionId: habit.id)),
      ),
    ];
    return Row(
      children: [
        for (final (icon, label, onTap) in items)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Material(
                color: C.surface,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
                    child: Column(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: icon == PhosphorIconsRegular.lifebuoy ? C.erro.withValues(alpha: 0.14) : C.mataSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, color: icon == PhosphorIconsRegular.lifebuoy ? C.erro : C.mata, size: 22),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          label,
                          style: ts(12.5, weight: FontWeight.w600),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.selected, required this.onChanged});

  final MissionCategory? selected;
  final ValueChanged<MissionCategory?> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, MissionCategory? value, IconData? icon) {
      final on = selected == value;
      return Padding(
        padding: const EdgeInsets.only(right: Space.s),
        child: ChoiceChip(
          avatar: icon == null ? null : Icon(icon, size: 17, color: on ? C.mata : C.ink2),
          label: Text(label, style: ts(14, weight: FontWeight.w600, color: on ? C.mata : C.ink)),
          selected: on,
          selectedColor: C.mataSoft,
          showCheckmark: false,
          side: BorderSide(color: on ? C.mata : C.line),
          onSelected: (_) => onChanged(value),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip('Todas', null, null),
          for (final c in MissionCategory.values) chip(c.label, c, c.icon),
        ],
      ),
    );
  }
}

class _MissionList extends StatelessWidget {
  const _MissionList({required this.active, this.header, this.filter});

  final bool active;
  final Widget? header;
  final MissionCategory? filter;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final all = active ? state.activeMissions : state.doneMissions;
    final list = filter == null ? all : all.where((m) => m.category == filter).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, Space.xxl),
      children: [
        Constrained(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (header != null) header!,
              if (list.isEmpty && active && filter == null)
                _EmptyMissions()
              else if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(Space.xxl),
                  child: Text(
                    active
                        ? filter == null
                            ? 'Nenhuma missão ativa. Que tal começar com R\$ 20?'
                            : 'Nenhuma missão de ${filter!.label.toLowerCase()} ativa.'
                        : 'Suas missões concluídas aparecem aqui.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              for (final (i, m) in list.indexed)
                FadeSlideIn(
                  key: ValueKey('${m.id}-$filter'),
                  delay: Duration(milliseconds: 40 * i),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: Space.m),
                    child: MissionCard(
                      mission: m,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => MissionDetailScreen(missionId: m.id)),
                      ),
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

class _EmptyMissions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        children: [
          const Mascot(mood: MascotMood.cheer, size: 120),
          const SizedBox(height: Space.m),
          Text('Sua primeira missão começa aqui', textAlign: TextAlign.center,
              style: ts(20, weight: FontWeight.w800, display: true)),
          const SizedBox(height: Space.s),
          Text(
            'Trave um valor a partir de R\$ 20. Cada etapa cumprida, como correr, meditar ou passar um dia sem '
            'fumar, devolve uma parte. O dinheiro é sempre seu.',
            textAlign: TextAlign.center,
            style: ts(15, color: C.ink2, height: 1.45),
          ),
          const SizedBox(height: Space.l),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NewMissionFlow())),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            icon: const Icon(PhosphorIconsRegular.plus),
            label: const Text('Criar minha primeira missão'),
          ),
        ],
      ),
    );
  }
}
