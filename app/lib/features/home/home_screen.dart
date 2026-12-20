import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../theme/tokens.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../missions/mission_detail_screen.dart';
import '../missions/new_mission_flow.dart';
import '../pix/pix_screen.dart';
import '../statement/statement_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onGoTo});

  final ValueChanged<int> onGoTo;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final active = state.activeMissions;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const LogoMark(size: 34),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: Text('Oi, ${state.userName}', style: ts(20, weight: FontWeight.w700, display: true)),
                    ),
                    IconButton(
                      tooltip: state.hideValues ? 'Mostrar valores' : 'Esconder valores',
                      onPressed: state.toggleHideValues,
                      icon: Icon(state.hideValues ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    ),
                    IconButton(
                      tooltip: 'Notificações',
                      onPressed: () => _showNotifications(context),
                      icon: const Badge(smallSize: 8, child: Icon(Icons.notifications_none_rounded)),
                    ),
                  ],
                ),
                const SizedBox(height: Space.m),
                const _BalanceHero(),
                const SizedBox(height: Space.l),
                _QuickActions(onGoTo: onGoTo),
                if (state.releasedAvailableCents > 0) ...[
                  const SizedBox(height: Space.l),
                  _ReleasedBanner(onTap: () => onGoTo(1)),
                ],
                SectionHeader('Suas missões', action: 'Ver todas', onAction: () => onGoTo(1)),
                for (final m in active.take(2))
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.m),
                    child: MissionCard(
                      mission: m,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => MissionDetailScreen(missionId: m.id)),
                      ),
                    ),
                  ),
                _NewMissionTile(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const NewMissionFlow()),
                  ),
                ),
                SectionHeader(
                  'Últimas movimentações',
                  action: 'Extrato',
                  onAction: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const StatementScreen()),
                  ),
                ),
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
                  child: Column(children: [for (final t in state.transactions.take(4)) TxTile(t)]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showNotifications(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Notificações', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Space.m),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.self_improvement_rounded, color: C.mente),
              title: Text('Meditação de hoje confirmada'),
              subtitle: Text('R\$ 6,00 liberados. Amanhã a etapa libera R\$ 7,00.'),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.directions_run_rounded, color: C.mata),
              title: Text('Sua corrida pode ser hoje'),
              subtitle: Text('A próxima etapa de Correr 5 km libera R\$ 11,00.'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceHero extends StatelessWidget {
  const _BalanceHero();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return AppCard(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Saldo disponível', style: ts(14, color: C.ink2, weight: FontWeight.w500)),
          const SizedBox(height: Space.xs),
          Semantics(
            label: 'Saldo disponível',
            child: Text(
              state.money(state.balanceCents),
              style: ts(36, weight: FontWeight.w700, display: true, tabular: true, letterSpacing: -0.5),
            ),
          ),
          const SizedBox(height: Space.l),
          const Divider(),
          const SizedBox(height: Space.m),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  icon: Icons.lock_outline_rounded,
                  color: C.cofre,
                  bg: C.cofreSoft,
                  label: 'Travado em missões',
                  value: state.money(state.lockedTotalCents),
                ),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: _MiniStat(
                  icon: Icons.eco_outlined,
                  color: C.bolso,
                  bg: C.ipeSoft,
                  label: 'Liberado para resgatar',
                  value: state.money(state.releasedAvailableCents),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.color,
    required this.bg,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 17, color: color),
        ),
        const SizedBox(width: Space.s),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: ts(12.5, color: C.ink3), maxLines: 2),
              const SizedBox(height: 2),
              Text(value, style: ts(16, weight: FontWeight.w700, tabular: true)),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onGoTo});

  final ValueChanged<int> onGoTo;

  @override
  Widget build(BuildContext context) {
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    final items = [
      (Icons.pix_rounded, 'Pix', () => onGoTo(2)),
      (Icons.qr_code_2_rounded, 'Receber', () => push(const PixReceiveScreen())),
      (Icons.add_task_rounded, 'Nova missão', () => push(const NewMissionFlow())),
      (Icons.receipt_long_outlined, 'Extrato', () => push(const StatementScreen())),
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
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Column(
                      children: [
                        Icon(icon, color: C.mata),
                        const SizedBox(height: 6),
                        Text(label, style: ts(13, weight: FontWeight.w600), textAlign: TextAlign.center),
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

class _ReleasedBanner extends StatelessWidget {
  const _ReleasedBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return AppCard(
      color: C.ipeSoft,
      onTap: onTap,
      child: Row(
        children: [
          const Icon(Icons.eco_rounded, color: C.bolso, size: 28),
          const SizedBox(width: Space.m),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: ts(15, color: C.ink),
                children: [
                  TextSpan(
                    text: state.money(state.releasedAvailableCents),
                    style: ts(15, weight: FontWeight.w800, tabular: true),
                  ),
                  const TextSpan(text: ' já são seus. Continue as missões e as próximas etapas liberam mais.'),
                ],
              ),
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: C.ink2),
        ],
      ),
    );
  }
}

class _NewMissionTile extends StatelessWidget {
  const _NewMissionTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.card),
        child: Container(
          padding: const EdgeInsets.all(Space.l),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            border: Border.all(color: C.mata.withValues(alpha: 0.35), width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: C.mataSoft, borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.add_rounded, color: C.mata),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Criar nova missão', style: ts(16, weight: FontWeight.w700)),
                    Text('Corpo, mente ou bolso. A partir de R\$ 20.', style: ts(13, color: C.ink3)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
