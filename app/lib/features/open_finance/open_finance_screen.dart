import 'package:flutter/material.dart';

import '../../theme/phosphor.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/duo_icon.dart';
import '../../widgets/mascot.dart';

/// Conectar outros bancos pelo Open Finance Brasil.
///
/// INTEGRAÇÃO (fase 2): o compartilhamento de dados exige ser participante do
/// Open Finance ou usar um agregador autorizado (ex.: Pluggy, Belvo). O fluxo
/// já segue as regras do consentimento: a pessoa escolhe a instituição, os
/// dados, o prazo (até 12 meses) e confirma no app do próprio banco. Trocar
/// [_requestConsent] pela chamada ao agregador.
class OpenFinanceScreen extends StatelessWidget {
  const OpenFinanceScreen({super.key});

  static const banks = [
    'Banco do Brasil', 'Bradesco', 'Caixa', 'C6 Bank', 'Inter', 'Itaú',
    'Mercado Pago', 'Nubank', 'PagBank', 'PicPay', 'Santander', 'Sicoob',
  ];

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
                      for (final (i, b) in banks.indexed) ...[
                        if (i > 0) Divider(height: 1, color: C.line.withValues(alpha: 0.6)),
                        InkWell(
                          onTap: () => _consentSheet(context, b),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Row(
                              children: [
                                _BankAvatar(name: b),
                                const SizedBox(width: Space.m),
                                Expanded(child: Text(b, style: ts(15.5, weight: FontWeight.w600))),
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

  Future<void> _consentSheet(BuildContext context, String bank) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ConsentSheet(bank: bank),
    );
  }
}

class _BankAvatar extends StatelessWidget {
  const _BankAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final initials = name.split(' ').where((w) => w.isNotEmpty && w[0] == w[0].toUpperCase()).take(2).map((w) => w[0]).join();
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: C.bg, shape: BoxShape.circle, border: Border.all(color: C.line)),
      child: Text(initials, style: ts(14, weight: FontWeight.w800, color: C.ink2)),
    );
  }
}

class _ConsentSheet extends StatefulWidget {
  const _ConsentSheet({required this.bank});

  final String bank;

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
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(
      content: Text('A conexão com ${widget.bank} será liberada na próxima versão. Seu pedido não envia nenhum dado.'),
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
            Text('Conectar ${widget.bank}', style: ts(22, weight: FontWeight.w800, display: true)),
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
              label: Text('Continuar no app do ${widget.bank}'),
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
