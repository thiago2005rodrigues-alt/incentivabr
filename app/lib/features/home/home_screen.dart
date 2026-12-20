import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../domain/money.dart';
import '../../theme/tokens.dart';
import '../../widgets/brand.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../insights/insights_screen.dart';
import '../menu/menu_sheet.dart';
import '../missions/mission_detail_screen.dart';
import '../missions/new_mission_flow.dart';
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
                    IconButton(
                      tooltip: 'Menu',
                      onPressed: () => showAppMenu(context, onGoTo),
                      icon: const Icon(Icons.menu_rounded),
                    ),
                    const LogoMark(size: 30),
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
                const SizedBox(height: Space.s),
                FadeSlideIn(child: _DailyCheer(name: state.userName)),
                const SizedBox(height: Space.m),
                const FadeSlideIn(delay: Duration(milliseconds: 80), child: _BalanceHero()),
                const SizedBox(height: Space.l),
                FadeSlideIn(delay: const Duration(milliseconds: 140), child: _QuickActions(onGoTo: onGoTo)),
                if (state.releasedAvailableCents > 0) ...[
                  const SizedBox(height: Space.l),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 200),
                    child: _ReleasedBanner(onTap: () => onGoTo(Tabs.missions)),
                  ),
                ],
                const SizedBox(height: Space.m),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 240),
                  child: Row(
                    children: [
                      Expanded(
                        child: _MiniCard(
                          icon: Icons.trending_up_rounded,
                          color: C.mata,
                          bg: C.mataSoft,
                          title: 'Investido',
                          value: state.money(state.investedTotalCents),
                          hint: '${state.investStreakMonths} meses seguidos',
                          onTap: () => onGoTo(Tabs.invest),
                        ),
                      ),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: _MiniCard(
                          icon: Icons.shield_moon_outlined,
                          color: C.cofre,
                          bg: C.cofreSoft,
                          title: 'Você segurou',
                          value: state.money(state.avoidedTotalCents),
                          hint: 'Ver meus gastos',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const InsightsScreen()),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SectionHeader('Suas missões', action: 'Ver todas', onAction: () => onGoTo(Tabs.missions)),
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
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.self_improvement_rounded, color: C.mente),
              title: Text('Meditação de hoje confirmada'),
              subtitle: Text('R\$ 6,00 liberados. Amanhã a etapa libera R\$ 7,00.'),
            ),
            ListTile(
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
            child: state.hideValues
                ? Text('R\$ ••••', style: ts(36, weight: FontWeight.w700, display: true, letterSpacing: -0.5))
                : CountUp(
                    cents: state.balanceCents,
                    format: formatBRL,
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
      (Icons.pix_rounded, 'Pix', () => onGoTo(Tabs.pix)),
      (Icons.pie_chart_outline_rounded, 'Meus gastos', () => push(const InsightsScreen())),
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
          Icon(Icons.eco_rounded, color: C.bolso, size: 28),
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
          Icon(Icons.chevron_right_rounded, color: C.ink2),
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
                child: Icon(Icons.add_rounded, color: C.mata),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Criar nova missão', style: ts(16, weight: FontWeight.w700)),
                    Text('Corpo, mente, bolso ou hábitos. A partir de R\$ 20.', style: ts(13, color: C.ink3)),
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

/// Saudação pela hora do dia + uma frase de apoio que muda todo dia.
class _DailyCheer extends StatelessWidget {
  const _DailyCheer({required this.name});

  final String name;

  static const _lines = [
    'Pequenos passos todo dia mudam tudo. Hoje é mais um.',
    'Cada gasto que você segura é um presente para o seu futuro.',
    'Recomeçar também é avançar. Siga no seu ritmo.',
    'Você está construindo algo maior do que parece.',
    'Cuidar do corpo, da mente e do bolso é cuidar de você.',
    'Constância vence pressa. Continue.',
    'Orgulho de quem não desiste: você.',
  ];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hello = now.hour < 12
        ? 'Bom dia'
        : now.hour < 18
            ? 'Boa tarde'
            : 'Boa noite';
    final line = _lines[(now.difference(DateTime(now.year)).inDays) % _lines.length];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.xs),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(text: '$hello! ', style: ts(15, weight: FontWeight.w700, color: C.mata)),
          TextSpan(text: line, style: ts(15, color: C.ink2)),
        ]),
      ),
    );
  }
}

class _MiniCard extends StatelessWidget {
  const _MiniCard({
    required this.icon,
    required this.color,
    required this.bg,
    required this.title,
    required this.value,
    required this.hint,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final String title;
  final String value;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(height: Space.s),
          Text(title, style: ts(13, color: C.ink3)),
          Text(value, style: ts(17, weight: FontWeight.w800, tabular: true), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(hint, style: ts(12.5, weight: FontWeight.w600, color: color), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}
