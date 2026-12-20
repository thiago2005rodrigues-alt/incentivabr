import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/open_finance.dart';

import '../../theme/phosphor.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/duo_icon.dart';
import '../../widgets/mascot.dart';
import '../banks/bank_widgets.dart';

/// Conectar outros bancos pelo Open Finance Brasil.
///
/// INTEGRAÇÃO (fase 2): o compartilhamento de dados exige ser participante do
/// Open Finance ou usar um agregador autorizado (ex.: Pluggy, Belvo). O fluxo
/// já segue as regras do consentimento: a pessoa escolhe a instituição, os
/// dados, o prazo (até 12 meses) e confirma no app do próprio banco. Trocar
/// [_requestConsent] pela chamada ao agregador.
class OpenFinanceScreen extends StatelessWidget {
  const OpenFinanceScreen({super.key});


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Conectar outros bancos')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FadeSlideIn(
                  child: AppCard(
                    padding: const EdgeInsets.all(Space.xl),
                    child: Row(
                      children: [
                        const Mascot(mood: MascotMood.happy, size: 84),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Todo o seu dinheiro num lugar só',
                                  style: ts(18, weight: FontWeight.w800, display: true)),
                              const SizedBox(height: 4),
                              Text(
                                'Pelo Open Finance, regulado pelo Banco Central, você traz saldos e gastos dos '
                                'outros bancos para cá e vê o quadro completo.',
                                style: ts(14, color: C.ink2, height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Space.m),
                for (final (icon, text) in const [
                  (PhosphorIconsDuotone.shieldCheck, 'Você escolhe o que compartilhar e por quanto tempo.'),
                  (PhosphorIconsDuotone.lockSimple, 'A autorização é feita no app do seu banco. Não pedimos senha.'),
                  (PhosphorIconsDuotone.arrowCounterClockwise, 'Dá para cancelar a qualquer momento, aqui ou no outro banco.'),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        IconBubble(icon, color: C.mata, background: C.mataSoft, size: 36, iconSize: 19),
                        const SizedBox(width: Space.m),
                        Expanded(child: Text(text, style: ts(14.5, height: 1.35))),
                      ],
                    ),
                  ),
                const SectionHeader('Escolha a instituição'),
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
                  child: Column(
                    children: [
                      for (final (i, b) in BankInfo.all.indexed) ...[
                        if (i > 0) Divider(height: 1, color: C.line.withValues(alpha: 0.6)),
                        InkWell(
                          onTap: AppScope.of(context).isLinked(b.id) ? null : () => _consentSheet(context, b),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                BankAvatar(bank: b, size: 40),
                                const SizedBox(width: Space.m),
                                Expanded(child: Text(b.name, style: ts(15.5, weight: FontWeight.w600))),
                                if (AppScope.of(context).isLinked(b.id))
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(PhosphorIconsRegular.checkCircle, size: 18, color: C.mata),
                                      const SizedBox(width: 4),
                                      Text('Conectado', style: ts(13, weight: FontWeight.w700, color: C.mata)),
                                    ],
                                  )
                                else
                                  Icon(PhosphorIconsRegular.caretRight, size: 16, color: C.ink3),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _consentSheet(BuildContext context, BankInfo bank) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ConsentSheet(bank: bank),
    );
  }
}

class _ConsentSheet extends StatefulWidget {
  const _ConsentSheet({required this.bank});

  final BankInfo bank;

  @override
  State<_ConsentSheet> createState() => _ConsentSheetState();
}

class _ConsentSheetState extends State<_ConsentSheet> {
  final _data = <String, bool>{
    'Contas e saldos': true,
    'Transações dos últimos 12 meses': true,
    'Cartão de crédito': true,
    'Investimentos': false,
  };
  int _months = 12;

  Future<void> _requestConsent() async {
    // INTEGRAÇÃO: aqui o agregador abre o app do banco para a pessoa confirmar.
    // Na demonstração, a confirmação é imediata e os dados são simulados.
    final state = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = state.connectBank(widget.bank.id, consentMonths: _months);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(
      content: Text(ok
          ? '${widget.bank.name} conectado. Veja na aba Bancos (dados de demonstração).'
          : '${widget.bank.name} já está conectado.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final any = _data.values.any((v) => v);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Conectar ${widget.bank.name}', style: ts(22, weight: FontWeight.w800, display: true)),
            const SizedBox(height: Space.xs),
            Text('Escolha o que o Incentiva BR poderá ver.', style: ts(15, color: C.ink2)),
            const SizedBox(height: Space.m),
            for (final k in _data.keys)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _data[k],
                onChanged: (v) => setState(() => _data[k] = v ?? false),
                title: Text(k, style: ts(15, weight: FontWeight.w600)),
              ),
            const SizedBox(height: Space.s),
            Text('Por quanto tempo', style: ts(14, weight: FontWeight.w700)),
            const SizedBox(height: Space.s),
            Wrap(
              spacing: Space.s,
              children: [
                for (final m in const [3, 6, 12])
                  ChoiceChip(
                    label: Text('$m meses'),
                    selected: _months == m,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _months = m),
                  ),
              ],
            ),
            const SizedBox(height: Space.xl),
            FilledButton.icon(
              onPressed: any ? _requestConsent : null,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              icon: const Icon(PhosphorIconsRegular.arrowSquareOut),
              label: Text('Continuar no app do ${widget.bank.label}'),
            ),
            const SizedBox(height: Space.s),
            Text(
              'Você será levado ao app do seu banco para confirmar. O Incentiva BR nunca pede sua senha.',
              textAlign: TextAlign.center,
              style: ts(12.5, color: C.ink3),
            ),
          ],
        ),
      ),
    );
  }
}
