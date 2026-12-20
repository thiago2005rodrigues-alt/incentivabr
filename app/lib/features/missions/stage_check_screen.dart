import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/money.dart';
import '../../theme/theme.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import 'continuity_sheet.dart';

/// Registrar etapa: busca a atividade na fonte (simulado), confirma e celebra.
class StageCheckScreen extends StatefulWidget {
  const StageCheckScreen({super.key, required this.missionId});

  final String missionId;

  @override
  State<StageCheckScreen> createState() => _StageCheckScreenState();
}

enum _Phase { searching, found, done }

class _StageCheckScreenState extends State<StageCheckScreen> {
  _Phase _phase = _Phase.searching;
  int _released = 0;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _phase = _Phase.found);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final m = state.byId(widget.missionId);
    return Scaffold(
      appBar: AppBar(title: Text(_phase == _Phase.done ? 'Etapa concluída' : 'Registrar etapa')),
      body: SafeArea(
        child: Constrained(
          maxWidth: 520,
          child: Padding(
            padding: const EdgeInsets.all(Space.xl),
            child: AnimatedSwitcher(
              duration: MediaQuery.of(context).disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 280),
              child: switch (_phase) {
                _Phase.searching => _Searching(key: const ValueKey('s'), mission: m),
                _Phase.found => _Found(
                    key: const ValueKey('f'),
                    mission: m,
                    onConfirm: () {
                      final v = state.completeStage(m.id, detail: _evidence(m).$1);
                      setState(() {
                        _released = v;
                        _phase = _Phase.done;
                      });
                    },
                  ),
                _Phase.done => _Celebrate(key: const ValueKey('d'), mission: m, released: _released),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Evidência simulada por categoria: (resumo, detalhes).
(String, List<(IconData, String, String)>) _evidence(Mission m) {
  switch (m.category) {
    case MissionCategory.corpo:
      return (
        '5,2 km em 31 min',
        [
          (PhosphorIconsRegular.ruler, 'Distância', '5,21 km'),
          (PhosphorIconsRegular.timer, 'Duração', '31 min 04 s'),
          (PhosphorIconsRegular.gauge, 'Ritmo médio', '5\'58" por km'),
          (PhosphorIconsRegular.watch, 'Registrado por', 'Apple Watch (GPS)'),
        ]
      );
    case MissionCategory.mente:
      return (
        '11 min · Respiração',
        [
          (PhosphorIconsRegular.flowerLotus, 'Mindfulness', '11 min'),
          (PhosphorIconsRegular.clock, 'Horário', 'Hoje, 06:40'),
          (PhosphorIconsRegular.deviceMobile, 'Registrado por', 'App de meditação'),
        ]
      );
    case MissionCategory.habito:
      return (
        'Check-in: ${m.goal.toLowerCase()}',
        [
          (PhosphorIconsRegular.cigaretteSlash, 'Check-in de hoje', 'Você confirmou a meta'),
          (PhosphorIconsRegular.piggyBank, 'Você deixou de gastar', 'cerca de R\$ 12'),
          (PhosphorIconsRegular.notePencil, 'Registrado por', m.source.label),
        ]
      );
    case MissionCategory.bolso:
      return (
        'Semana sem delivery',
        [
          (PhosphorIconsRegular.receipt, 'Compras em delivery', 'Nenhuma em 7 dias'),
          (PhosphorIconsRegular.piggyBank, 'Você deixou de gastar', 'cerca de R\$ 96'),
          (PhosphorIconsRegular.bank, 'Verificado por', 'Sua conta Incentiva'),
        ]
      );
  }
}

class _Searching extends StatelessWidget {
  const _Searching({super.key, required this.mission});

  final Mission mission;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 64,
          height: 64,
          child: CircularProgressIndicator(color: mission.category.color, strokeWidth: 5),
        ),
        const SizedBox(height: Space.xl),
        Text(
          'Procurando sua atividade em ${mission.source.label}…',
          textAlign: TextAlign.center,
          style: ts(18, weight: FontWeight.w700, display: true),
        ),
        const SizedBox(height: Space.s),
        Text(
          'Lemos só o necessário para confirmar a meta. Rota e frequência cardíaca não saem do seu celular.',
          textAlign: TextAlign.center,
          style: ts(14, color: C.ink3, height: 1.45),
        ),
      ],
    );
  }
}

class _Found extends StatelessWidget {
  const _Found({super.key, required this.mission, required this.onConfirm});

  final Mission mission;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final m = mission;
    final (summary, rows) = _evidence(m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(PhosphorIconsRegular.sealCheck, color: C.mata),
            const SizedBox(width: Space.s),
            Expanded(child: Text('Encontramos sua atividade', style: ts(20, weight: FontWeight.w800, display: true))),
          ],
        ),
        const SizedBox(height: Space.l),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CategoryBadge(m.category, compact: true),
                  const SizedBox(width: Space.m),
                  Expanded(child: Text(summary, style: ts(17, weight: FontWeight.w700))),
                ],
              ),
              const SizedBox(height: Space.m),
              const Divider(),
              for (final (icon, label, value) in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(icon, size: 18, color: C.ink3),
                      const SizedBox(width: Space.s),
                      Expanded(child: Text(label, style: ts(15, color: C.ink2))),
                      Text(value, style: ts(15, weight: FontWeight.w600, tabular: true)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: Space.l),
        AppCard(
          color: C.ipeSoft,
          child: Row(
            children: [
              Icon(PhosphorIconsRegular.plant, color: C.bolso),
              const SizedBox(width: Space.m),
              Expanded(
                child: Text.rich(TextSpan(
                  style: ts(15),
                  children: [
                    const TextSpan(text: 'Esta etapa libera '),
                    TextSpan(text: formatBRL(m.nextReleaseCents), style: ts(15, weight: FontWeight.w800, tabular: true)),
                    if (m.streak > 0) TextSpan(text: ' (sequência de ${m.streak} etapas)'),
                  ],
                )),
              ),
            ],
          ),
        ),
        const Spacer(),
        FilledButton(
          onPressed: onConfirm,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          child: const Text('Confirmar etapa'),
        ),
        const SizedBox(height: Space.s),
        TextButton(
          onPressed: () => _notFound(context),
          child: const Text('Essa não é minha atividade de hoje'),
        ),
      ],
    );
  }

  void _notFound(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sua atividade não apareceu?', style: ts(20, weight: FontWeight.w800, display: true)),
            const SizedBox(height: Space.s),
            Text(
              'Faltou bateria ou o relógio não sincronizou? Acontece. Escolha o que fazer:',
              style: ts(15, color: C.ink2, height: 1.45),
            ),
            const SizedBox(height: Space.m),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(PhosphorIconsRegular.arrowsClockwise, color: C.mata),
              title: Text('Sincronizar de novo'),
              subtitle: Text('Abra o app de corrida e volte aqui'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(PhosphorIconsRegular.headset, color: C.mata),
              title: Text('Pedir revisão de uma pessoa'),
              subtitle: Text('Resposta em até 24 h. Sua sequência fica guardada.'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Celebrate extends StatelessWidget {
  const _Celebrate({super.key, required this.mission, required this.released});

  final Mission mission;
  final int released;

  @override
  Widget build(BuildContext context) {
    final m = mission;
    final reduce = MediaQuery.of(context).disableAnimations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: reduce ? 1.0 : 0.0, end: 1.0),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, 40 * (1 - t)),
            child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
          ),
          child: Column(
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(color: C.ipe, shape: BoxShape.circle),
                child: Icon(PhosphorIconsRegular.plant, size: 56, color: C.ink),
              ),
              const SizedBox(height: Space.xl),
              Semantics(
                liveRegion: true,
                child: Text(
                  '+${formatBRL(released)}',
                  style: ts(48, weight: FontWeight.w800, display: true, tabular: true, color: C.mata),
                ),
              ),
              Text('liberados para você', style: ts(18, weight: FontWeight.w600, color: C.ink2)),
            ],
          ),
        ),
        const SizedBox(height: Space.xl),
        AppCard(
          child: Column(
            children: [
              MissionProgressBar(progress: m.progress, height: 12),
              const SizedBox(height: Space.m),
              Text(
                m.finished
                    ? 'Missão completa! Seus ${formatBRLShort(m.lockedCents)} estão todos liberados.'
                    : '${formatBRL(m.releasedCents)} de ${formatBRLShort(m.lockedCents)}. Próxima etapa libera ${formatBRL(m.nextReleaseCents)}.',
                textAlign: TextAlign.center,
                style: ts(15, color: C.ink2),
              ),
            ],
          ),
        ),
        const Spacer(),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          child: const Text('Continuar a missão'),
        ),
        const SizedBox(height: Space.s),
        OutlinedButton(
          onPressed: () => _withdraw(context),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          child: Text('Resgatar ${formatBRL(m.availableToWithdrawCents)}'),
        ),
      ],
    );
  }

  Future<void> _withdraw(BuildContext context) async {
    final state = AppScope.of(context);
    final choice = await showContinuitySheet(context, mission);
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (choice == ContinuityChoice.withdraw) {
      final v = state.withdraw(mission.id);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text('${formatBRL(v)} foram para o seu saldo.')));
    } else if (choice == ContinuityChoice.keepGoing) {
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(content: Text('Boa! A próxima etapa libera ${formatBRL(mission.nextReleaseCents)}.')),
      );
    }
  }
}
