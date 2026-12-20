import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/money.dart';
import '../../domain/release_curve.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import 'mission_detail_screen.dart';

/// Ritmos de liberação oferecidos na criação.
enum Pace { calmo, equilibrado, rapido }

extension PaceInfo on Pace {
  String get label => switch (this) {
        Pace.calmo => 'Mais etapas',
        Pace.equilibrado => 'Equilibrado',
        Pace.rapido => 'Menos etapas',
      };

  String get hint => switch (this) {
        Pace.calmo => 'Valores menores, hábito mais longo',
        Pace.equilibrado => 'Recomendado para começar',
        Pace.rapido => 'Valores maiores por etapa',
      };

  /// Fração do valor travado que a primeira etapa libera (em milésimos).
  int get basePerMille => switch (this) {
        Pace.calmo => 5,
        Pace.equilibrado => 10,
        Pace.rapido => 25,
      };
}

/// Monta a curva a partir do valor travado e do ritmo.
/// Ex.: R$ 500 equilibrado → base R$ 5, +R$ 2 por etapa seguida, teto R$ 25.
ReleaseCurve curveFor(int lockedCents, Pace pace) {
  var base = (lockedCents * pace.basePerMille / 1000).round();
  if (base < 100) base = 100;
  base = (base / 50).round() * 50; // arredonda para 50 centavos
  if (base < 100) base = 100;
  final step = ((base * 0.4) / 50).round() * 50;
  return ReleaseCurve(
    lockedCents: lockedCents,
    baseCents: base,
    stepCents: step,
    capCents: base * 5,
  );
}

class NewMissionFlow extends StatefulWidget {
  const NewMissionFlow({super.key, this.initialTemplate});

  /// Missão já escolhida (ex.: sugerida na segunda chance do Pix). Começa no passo 2.
  final MissionTemplate? initialTemplate;

  @override
  State<NewMissionFlow> createState() => _NewMissionFlowState();
}

class _NewMissionFlowState extends State<NewMissionFlow> {
  late int _step = widget.initialTemplate == null ? 0 : 1;
  late MissionTemplate? _template = widget.initialTemplate;
  int _lockedCents = 50000;
  Pace _pace = Pace.equilibrado;
  bool _consent = false;

  static const _titles = ['Escolha a missão', 'Quanto travar', 'Ritmo de liberação', 'Revise e comece'];

  bool get _needsConsent =>
      _template != null &&
      _template!.source != VerificationSource.incentiva &&
      _template!.source != VerificationSource.checkin;

  bool _canAdvance(AppState state) => switch (_step) {
        0 => _template != null,
        1 => _lockedCents >= 2000 && _lockedCents <= state.balanceCents,
        2 => true,
        _ => !_needsConsent || _consent,
      };

  void _next(AppState state) {
    if (_step < 3) {
      setState(() => _step++);
      return;
    }
    final curve = curveFor(_lockedCents, _pace);
    final m = state.createMission(
      template: _template!,
      lockedCents: _lockedCents,
      baseCents: curve.baseCents,
      stepCents: curve.stepCents,
      capCents: curve.capCents,
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => MissionDetailScreen(missionId: m.id)),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Missão criada. ${formatBRL(_lockedCents)} travados esperando por você.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: _step == 0 ? 'Fechar' : 'Voltar',
          icon: Icon(_step == 0 ? PhosphorIconsRegular.x : PhosphorIconsRegular.arrowLeft),
          onPressed: () => _step == 0 ? Navigator.of(context).pop() : setState(() => _step--),
        ),
        title: Text('Nova missão · ${_step + 1} de 4'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_step + 1) / 4,
            color: C.mata,
            backgroundColor: C.line,
            minHeight: 4,
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.m),
          child: Constrained(
            child: FilledButton(
              onPressed: _canAdvance(state) ? () => _next(state) : null,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              child: Text(_step < 3 ? 'Continuar' : 'Travar ${formatBRLShort(_lockedCents)} e começar'),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_titles[_step], style: ts(26, weight: FontWeight.w800, display: true)),
                const SizedBox(height: Space.l),
                switch (_step) {
                  0 => _pickTemplate(),
                  1 => _pickAmount(state),
                  2 => _pickPace(),
                  _ => _review(state),
                },
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pickTemplate() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final cat in MissionCategory.values) ...[
          Padding(
            padding: const EdgeInsets.only(top: Space.s, bottom: Space.s),
            child: Row(
              children: [
                CategoryBadge(cat),
                const SizedBox(width: Space.s),
                Expanded(child: Text(cat.description, style: ts(13, color: C.ink3))),
              ],
            ),
          ),
          for (final t in AppState.templates.where((t) => t.category == cat))
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: _SelectTile(
                selected: identical(_template, t),
                title: t.title,
                subtitle: '${t.goal} · ${t.source.label}',
                onTap: () => setState(() {
                  _template = t;
                  _consent = false;
                }),
              ),
            ),
        ],
      ],
    );
  }

  Widget _pickAmount(AppState state) {
    const options = [5000, 10000, 20000, 50000, 100000];
    final tooMuch = _lockedCents > state.balanceCents;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Use um dinheiro que você não vai precisar agora. Ele continua seu e volta quando você quiser.',
          style: ts(15, color: C.ink2, height: 1.45),
        ),
        const SizedBox(height: Space.xl),
        Center(
          child: Text(
            formatBRL(_lockedCents),
            style: ts(44, weight: FontWeight.w800, display: true, tabular: true, color: tooMuch ? C.erro : C.ink),
          ),
        ),
        const SizedBox(height: Space.s),
        Center(
          child: Text(
            tooMuch
                ? 'Seu saldo é ${formatBRL(state.balanceCents)}. Escolha um valor menor.'
                : 'Saldo disponível: ${formatBRL(state.balanceCents)}',
            style: ts(14, color: tooMuch ? C.erro : C.ink3),
          ),
        ),
        const SizedBox(height: Space.xl),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          alignment: WrapAlignment.center,
          children: [
            for (final o in options)
              ChoiceChip(
                label: Text(formatBRLShort(o), style: ts(15, weight: FontWeight.w600, tabular: true)),
                selected: _lockedCents == o,
                selectedColor: C.mataSoft,
                showCheckmark: false,
                side: BorderSide(color: _lockedCents == o ? C.mata : C.line),
                onSelected: (_) => setState(() => _lockedCents = o),
              ),
          ],
        ),
        const SizedBox(height: Space.l),
        Slider(
          value: _lockedCents.toDouble().clamp(2000.0, 200000.0),
          min: 2000,
          max: 200000,
          divisions: 198,
          activeColor: C.mata,
          label: formatBRLShort(_lockedCents),
          onChanged: (v) => setState(() => _lockedCents = (v / 1000).round() * 1000),
        ),
        Row(
          children: [
            Text('R\$ 20', style: ts(13, color: C.ink3)),
            const Spacer(),
            Text('R\$ 2.000', style: ts(13, color: C.ink3)),
          ],
        ),
      ],
    );
  }

  Widget _pickPace() {
    final curve = curveFor(_lockedCents, _pace);
    final preview = curve.preview(count: 10);
    final best = curve.stagesToFinish(releasedCents: 0, streak: 0);
    final worst = curve.stagesToFinish(releasedCents: 0, streak: 0, keepStreak: false);
    final maxV = preview.isEmpty ? 1 : preview.reduce((a, b) => a > b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in Pace.values)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: _SelectTile(
              selected: _pace == p,
              title: p.label,
              subtitle: '${p.hint} · primeira etapa ${formatBRL(curveFor(_lockedCents, p).baseCents)}',
              onTap: () => setState(() => _pace = p),
            ),
          ),
        const SizedBox(height: Space.l),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('As 10 primeiras etapas, se você não parar', style: ts(15, weight: FontWeight.w700)),
              const SizedBox(height: Space.l),
              SizedBox(
                height: 110,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final v in preview)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                formatBRLShort(v).replaceFirst('R\$ ', ''),
                                style: ts(10.5, weight: FontWeight.w700, color: C.mata, tabular: true),
                                maxLines: 1,
                                overflow: TextOverflow.clip,
                              ),
                              const SizedBox(height: 3),
                              Container(
                                height: 76 * v / maxV,
                                decoration: BoxDecoration(color: C.mata, borderRadius: BorderRadius.circular(6)),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Space.l),
              Text(
                'Liberação: ${formatBRL(curve.baseCents)} na primeira etapa, mais ${formatBRL(curve.stepCents)} a cada etapa seguida, até ${formatBRL(curve.capCents)}. Resgatar no meio volta o valor para ${formatBRL(curve.baseCents)}.',
                style: ts(14, color: C.ink2, height: 1.45),
              ),
              const SizedBox(height: Space.s),
              Text(
                'Você libera tudo em $best etapas sem parar, ou em até $worst se resgatar sempre.',
                style: ts(14, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _review(AppState state) {
    final t = _template!;
    final curve = curveFor(_lockedCents, _pace);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            children: [
              _ReviewRow(label: 'Missão', value: t.title),
              _ReviewRow(label: 'Meta de cada etapa', value: t.goal),
              _ReviewRow(label: 'Valor travado', value: formatBRL(_lockedCents)),
              _ReviewRow(label: 'Primeira etapa libera', value: formatBRL(curve.baseCents)),
              _ReviewRow(label: 'Cada etapa seguida soma', value: formatBRL(curve.stepCents)),
              _ReviewRow(label: 'Comprovação', value: t.source.label, last: true),
            ],
          ),
        ),
        const SizedBox(height: Space.l),
        if (_needsConsent)
          AppCard(
            color: C.cofreSoft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(PhosphorIconsRegular.firstAid, color: C.cofre),
                    const SizedBox(width: Space.s),
                    Expanded(child: Text('Seus dados de saúde', style: ts(16, weight: FontWeight.w700))),
                  ],
                ),
                const SizedBox(height: Space.s),
                Text(
                  'Para confirmar as etapas, o Incentiva BR lê em ${t.source.label} só a distância, a duração e se o registro foi automático. Guardamos apenas "meta cumprida em tal dia". Você pode revogar quando quiser no Perfil.',
                  style: ts(14, color: C.ink2, height: 1.45),
                ),
                const SizedBox(height: Space.s),
                CheckboxListTile(
                  value: _consent,
                  onChanged: (v) => setState(() => _consent = v ?? false),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: C.mata,
                  title: Text('Autorizo o uso desses dados só para esta missão', style: ts(15, weight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        const SizedBox(height: Space.l),
        Text(
          'Você pode encerrar a missão quando quiser e receber todo o valor travado de volta, sem multa. O dinheiro fica na sua conta de pagamento no ${state.partnerName}.',
          style: ts(13, color: C.ink3, height: 1.45),
        ),
      ],
    );
  }
}

class _SelectTile extends StatelessWidget {
  const _SelectTile({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? C.mataSoft : C.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(Space.l),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: selected ? C.mata : C.line, width: selected ? 2 : 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: ts(16, weight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: ts(13, color: C.ink3)),
                    ],
                  ),
                ),
                Icon(
                  selected ? PhosphorIconsRegular.radioButton : PhosphorIconsRegular.circle,
                  color: selected ? C.mata : C.ink3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.label, required this.value, this.last = false});

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: C.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: ts(14, color: C.ink3))),
          const SizedBox(width: Space.m),
          Flexible(
            child: Text(value, textAlign: TextAlign.right, style: ts(15, weight: FontWeight.w600, tabular: true)),
          ),
        ],
      ),
    );
  }
}
