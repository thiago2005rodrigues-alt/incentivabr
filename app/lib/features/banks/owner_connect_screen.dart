import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/app_state.dart';
import '../../theme/phosphor.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/duo_icon.dart';

/// Configuração da conexão real com os bancos (Open Finance pelo Meu Pluggy).
/// Só a conta do dono vê esta tela. Nenhuma senha de banco passa pelo app:
/// a autorização acontece no app do próprio banco.
class OwnerConnectScreen extends StatefulWidget {
  const OwnerConnectScreen({super.key});

  @override
  State<OwnerConnectScreen> createState() => _OwnerConnectScreenState();
}

class _OwnerConnectScreenState extends State<OwnerConnectScreen> {
  bool _checking = false;

  static final _meuPluggy = Uri.parse('https://meu.pluggy.ai');
  static final _secrets = Uri.parse('https://supabase.com/dashboard/project/vgzqamlqdodfqswgljei/functions/secrets');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    if (state.connStatus == null && !_checking) {
      _checking = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _check() : null);
    }
  }

  Future<void> _check() async {
    if (mounted) setState(() => _checking = true);
    await AppScope.of(context).refreshConnectionStatus();
    if (mounted) setState(() => _checking = false);
  }

  Future<void> _open(Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Abra no navegador: $uri')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final st = state.connStatus;
    final configured = st?.configured ?? false;
    final steps = <(String, String, String?, Uri?)>[
      (
        'Crie sua conta no Meu Pluggy',
        'É o portal gratuito da Pluggy para uso pessoal. Use o mesmo CPF da sua conta.',
        'Abrir o Meu Pluggy',
        _meuPluggy,
      ),
      (
        'Conecte seus bancos lá',
        'Nubank, Banco do Brasil, Santander, Bradesco... Cada banco abre o próprio app para você confirmar. Ninguém vê sua senha.',
        null,
        null,
      ),
      (
        'Ative o Acesso à API',
        'No Meu Pluggy, abra "Acesso à API", ative e marque as conexões. Anote o Client ID, o Client Secret e o id de cada conexão (itemId).',
        null,
        null,
      ),
      (
        'Guarde as chaves no Supabase',
        'Em Edge Functions > Secrets, crie PLUGGY_CLIENT_ID, PLUGGY_CLIENT_SECRET e PLUGGY_ITEM_IDS (os itemIds separados por vírgula). Não mande essas chaves por chat.',
        'Abrir os segredos',
        _secrets,
      ),
      (
        'Sincronize',
        'Volte aqui e toque em Verificar. Depois disso, o app sincroniza sozinho quando você entra (se passou mais de 6 horas).',
        null,
        null,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Conectar meus bancos')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  color: configured ? C.mataSoft : C.ipeSoft,
                  child: Row(
                    children: [
                      DuoIcon(
                        configured ? PhosphorIconsDuotone.checkCircle : PhosphorIconsDuotone.plugsConnected,
                        color: configured ? C.mata : C.bolso,
                        size: 30,
                      ),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _checking
                                  ? 'Verificando...'
                                  : st?.error != null
                                      ? 'Não deu para verificar'
                                      : configured
                                          ? 'Conexão pronta: ${st!.connections} ${st.connections == 1 ? 'banco' : 'bancos'}'
                                          : 'Falta configurar',
                              style: ts(16, weight: FontWeight.w800),
                            ),
                            Text(
                              st?.error ??
                                  (st?.lastSyncAt != null
                                      ? 'Última sincronização: ${_when(st!.lastSyncAt!)}${st.lastOk == false ? ' (falhou)' : ''}'
                                      : 'Ainda não sincronizado.'),
                              style: ts(13, color: C.ink2),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.m),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _checking ? null : _check,
                        icon: const Icon(PhosphorIconsRegular.arrowsClockwise, size: 18),
                        label: const Text('Verificar'),
                      ),
                    ),
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: !configured || state.syncing
                            ? null
                            : () async {
                                final messenger = ScaffoldMessenger.of(context);
                                final r = await state.syncRealBanks();
                                messenger.showSnackBar(SnackBar(content: Text(r.message)));
                              },
                        icon: state.syncing
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(PhosphorIconsRegular.plugsConnected, size: 18),
                        label: const Text('Sincronizar agora'),
                      ),
                    ),
                  ],
                ),
                if (st?.lastMessage != null) ...[
                  const SizedBox(height: Space.s),
                  Text(st!.lastMessage!, style: ts(12.5, color: C.ink3)),
                ],
                const SectionHeader('Passo a passo'),
                for (final (i, (title, text, action, uri)) in steps.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.s),
                    child: AppCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: configured && i < 4 ? C.mata : C.mataSoft,
                              shape: BoxShape.circle,
                            ),
                            child: configured && i < 4
                                ? Icon(PhosphorIconsRegular.check, size: 16, color: C.onPrimary)
                                : Text('${i + 1}', style: ts(14, weight: FontWeight.w800, color: C.mata)),
                          ),
                          const SizedBox(width: Space.m),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: ts(15.5, weight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(text, style: ts(13.5, color: C.ink2, height: 1.4)),
                                if (action != null && uri != null)
                                  TextButton.icon(
                                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                                    onPressed: () => _open(uri),
                                    icon: const Icon(PhosphorIconsRegular.arrowSquareOut, size: 16),
                                    label: Text(action),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: Space.s),
                SupportNote(
                  'Só leitura: o Incentiva BR vê saldos, extratos, faturas e empréstimos, mas não movimenta dinheiro nos outros bancos. '
                  'Para parar, cancele o consentimento no Meu Pluggy ou no app do banco.',
                  icon: PhosphorIconsRegular.shieldCheck,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _when(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'agora há pouco';
    if (diff.inMinutes < 60) return 'há ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'há ${diff.inHours} h';
    return 'há ${diff.inDays} dias';
  }
}
