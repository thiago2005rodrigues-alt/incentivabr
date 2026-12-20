import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/money.dart';
import '../../theme/theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../habits/habit_panel.dart';
import '../run/run_screen.dart';
import 'continuity_sheet.dart';
import 'stage_check_screen.dart';

class MissionDetailScreen extends StatelessWidget {
  const MissionDetailScreen({super.key, required this.missionId});

  final String missionId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final m = state.byId(missionId);
    final active = !m.closed && !m.finished;
    return Scaffold(
      appBar: AppBar(
        title: Text(m.title),
        actions: [
          if (active)
            PopupMenuButton<String>(
              tooltip: 'Mais opções',
              onSelected: (v) {
                if (v == 'close') _confirmClose(context, state, m);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'close', child: Text('Encerrar missão')),
              ],
            ),
        ],
      ),
      bottomNavigationBar: active
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.m),
                child: Constrained(
                  child: Row(
                    children: [
                      if (m.availableToWithdrawCents > 0) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _withdrawFlow(context, state, m),
                            child: Text('Resgatar ${formatBRLShort(m.availableToWithdrawCents)}'),
                          ),
                        ),
                        const SizedBox(width: Space.s),
                      ],
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => m.trackable
                                  ? RunScreen(missionId: m.id, walk: m.title.startsWith('Caminhar'))
                                  : StageCheckScreen(missionId: m.id),
                            ),
                          ),
                          icon: Icon(m.trackable ? PhosphorIconsRegular.personSimpleRun : PhosphorIconsRegular.checkCircle),
                          label: Text(m.trackable ? 'Começar ${m.title.startsWith('Caminhar') ? 'caminhada' : 'corrida'}' : 'Registrar etapa'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (m.habit != null && active) ...[
                  HabitPanel(mission: m),
                  const SizedBox(height: Space.l),
                ],
                _Header(mission: m),
                const SizedBox(height: Space.l),
                _ReleaseChart(mission: m),
                SectionHeader(active ? 'Próximas etapas' : 'Resumo'),
                if (active) _Trail(mission: m) else _DoneSummary(mission: m),
                const SectionHeader('Histórico'),
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
                  child: Column(
                    children: [
                      for (final h in m.history)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: C.mataSoft,
                            child: Icon(PhosphorIconsRegular.check, color: C.mata),
                          ),
                          title: Text(h.detail, style: ts(15, weight: FontWeight.w600)),
                          subtitle: Text('${formatDay(h.date)} · via ${m.source.label}', style: ts(13, color: C.ink3)),
                          trailing: Text(
                            formatBRL(h.releasedCents, showPlus: true),
                            style: ts(15, weight: FontWeight.w700, tabular: true, color: C.mata),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.l),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(PhosphorIconsRegular.info, size: 18, color: C.ink3),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: Text(
                        'O dinheiro travado é seu. Você pode encerrar a missão quando quiser e receber todo o valor de volta, sem multa.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _withdrawFlow(BuildContext context, AppState state, Mission m) async {
    final choice = await showContinuitySheet(context, m);
    if (!context.mounted) return;
    if (choice == ContinuityChoice.withdraw) {
      final v = state.withdraw(m.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${formatBRL(v)} foram para o seu saldo.')),
      );
    } else if (choice == ContinuityChoice.keepGoing) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Boa! A próxima etapa libera ${formatBRL(m.nextReleaseCents)}.')),
      );
    }
  }

  Future<void> _confirmClose(BuildContext context, AppState state, Mission m) async {
    final total = m.stillLockedCents + m.availableToWithdrawCents;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Encerrar ${m.title}?', style: ts(20, weight: FontWeight.w700, display: true)),
        content: Text(
          '${formatBRL(total)} voltam para o seu saldo, sem multa. Sua sequência de ${m.streak} etapas termina aqui.',
          style: ts(15, color: C.ink2, height: 1.45),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Manter missão')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: C.erro),
            child: const Text('Encerrar e devolver'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      state.closeMission(m.id);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Missão encerrada. ${formatBRL(total)} voltaram para o seu saldo.')),
      );
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.mission});

  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final m = mission;
    final state = AppScope.of(context);
    return AppCard(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryBadge(m.category),
              const Spacer(),
              Icon(m.source.icon, size: 16, color: C.ink3),
              const SizedBox(width: 4),
              Flexible(
                child: Text(m.source.label, style: ts(13, color: C.ink3), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          const SizedBox(height: Space.l),
          Text('Meta: ${m.goal}', style: ts(15, color: C.ink2)),
          const SizedBox(height: Space.m),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                state.money(m.releasedCents),
                style: ts(32, weight: FontWeight.w700, display: true, tabular: true),
              ),
              const SizedBox(width: Space.s),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('de ${formatBRLShort(m.lockedCents)} liberados', style: ts(15, color: C.ink2)),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          MissionProgressBar(progress: m.progress, height: 12),
          const SizedBox(height: Space.l),
          Row(
            children: [
              _Stat(label: 'Etapas feitas', value: '${m.stagesDone}'),
              _Stat(label: 'Sequência', value: '${m.streak}'),
              _Stat(label: 'Para resgatar', value: state.money(m.availableToWithdrawCents)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: ts(18, weight: FontWeight.w700, display: true, tabular: true)),
          Text(label, style: ts(13, color: C.ink3)),
        ],
      ),
    );
  }
}

/// Barras com o valor das próximas etapas se a pessoa continuar.
class _ReleaseChart extends StatelessWidget {
  const _ReleaseChart({required this.mission});

  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final m = mission;
    final past = m.history.reversed.map((h) => h.releasedCents).toList();
    final future = (m.closed || m.finished)
        ? <int>[]
        : m.curve.preview(releasedCents: m.releasedCents, streak: m.streak, count: 8);
    final all = [...past, ...future];
    if (all.isEmpty) return const SizedBox.shrink();
    final maxV = all.reduce((a, b) => a > b ? a : b);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Quanto cada etapa libera', style: ts(16, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('Continuar sem resgatar faz o valor subir até ${formatBRL(m.curve.capCents)}.', style: ts(13, color: C.ink3)),
          const SizedBox(height: Space.l),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < all.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            formatBRLShort(all[i]).replaceFirst('R\$ ', ''),
                            style: ts(10.5, weight: FontWeight.w700, color: i < past.length ? C.ink2 : C.mata, tabular: true),
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                          ),
                          const SizedBox(height: 3),
                          Container(
                            height: 80 * all[i] / maxV,
                            decoration: BoxDecoration(
                              color: i < past.length ? m.category.color : m.category.soft,
                              borderRadius: BorderRadius.circular(6),
                              border: i < past.length ? null : Border.all(color: m.category.color, width: 1.2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.s),
          Row(
            children: [
              Flexible(child: _Legend(color: m.category.color, filled: true, label: 'Feitas')),
              const SizedBox(width: Space.l),
              Flexible(child: _Legend(color: m.category.color, filled: false, label: 'Se você continuar')),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.filled, required this.label});

  final Color color;
  final bool filled;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: filled ? color : Colors.transparent,
            border: Border.all(color: color, width: 1.5),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(child: Text(label, style: ts(13, color: C.ink2))),
      ],
    );
  }
}

/// Trilha vertical: etapa atual em destaque e as seguintes com o valor que liberam.
class _Trail extends StatelessWidget {
  const _Trail({required this.mission});

  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final m = mission;
    final next = m.curve.preview(releasedCents: m.releasedCents, streak: m.streak, count: 4);
    return AppCard(
      child: Column(
        children: [
          for (var i = 0; i < next.length; i++)
            _TrailStep(
              index: m.stagesDone + i + 1,
              value: next[i],
              current: i == 0,
              last: i == next.length - 1,
              color: m.category.color,
              label: i == 0 ? 'Etapa de hoje: ${m.goal}' : 'Etapa ${m.stagesDone + i + 1}',
            ),
        ],
      ),
    );
  }
}

class _TrailStep extends StatelessWidget {
  const _TrailStep({
    required this.index,
    required this.value,
    required this.current,
    required this.last,
    required this.color,
    required this.label,
  });

  final int index;
  final int value;
  final bool current;
  final bool last;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: current ? color : C.surface,
                    border: Border.all(color: current ? color : C.line, width: 2),
                  ),
                  child: Text(
                    '$index',
                    style: ts(12, weight: FontWeight.w700, color: current ? C.on(color) : C.ink3),
                  ),
                ),
                if (!last) Expanded(child: Container(width: 2, color: C.line)),
              ],
            ),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: 4, bottom: last ? 0 : Space.l),
              child: Text(
                label,
                style: ts(15, weight: current ? FontWeight.w700 : FontWeight.w500, color: current ? C.ink : C.ink2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '+${formatBRL(value)}',
              style: ts(15, weight: FontWeight.w700, tabular: true, color: current ? C.mata : C.ink3),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoneSummary extends StatelessWidget {
  const _DoneSummary({required this.mission});

  final Mission mission;

  @override
  Widget build(BuildContext context) {
    final m = mission;
    return AppCard(
      color: C.mataSoft,
      child: Row(
        children: [
          Icon(PhosphorIconsRegular.trophy, color: C.mata, size: 28),
          const SizedBox(width: Space.m),
          Expanded(
            child: Text(
              m.closed && !m.finished
                  ? 'Missão encerrada antes do fim. Todo o valor voltou para o seu saldo.'
                  : 'Missão completa! Você liberou ${formatBRL(m.lockedCents)} cuidando de você.',
              style: ts(15, weight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
