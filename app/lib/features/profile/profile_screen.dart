import 'package:flutter/material.dart';
import '../../theme/phosphor.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../intro/intro_screen.dart';
import '../menu/theme_sheet.dart';
import '../onboarding/auth_sheets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Perfil', style: ts(24, weight: FontWeight.w800, display: true))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(Space.xl),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: C.mataSoft,
                        child: Text(state.userInitials, style: ts(18, weight: FontWeight.w800, color: C.mata, display: true)),
                      ),
                      const SizedBox(width: Space.l),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(state.userFullName, style: ts(18, weight: FontWeight.w700)),
                            Text('CPF ${state.userCpfMasked}', style: ts(14, color: C.ink3)),
                            if (state.account != null)
                              Text(state.account!.email, style: ts(13.5, color: C.ink3), overflow: TextOverflow.ellipsis),
                            if (!state.signedIn)
                              Text('Modo visitante: nada fica salvo', style: ts(13.5, color: C.bolso, weight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionHeader('Fontes de verificação'),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  child: Column(
                    children: [
                      for (final s in [VerificationSource.appleSaude, VerificationSource.healthConnect, VerificationSource.strava])
                        SwitchListTile(
                          value: state.connections[s] ?? false,
                          onChanged: (_) => state.toggleConnection(s),
                          secondary: Icon(s.icon, color: C.ink2),
                          title: Text(s.label, style: ts(15, weight: FontWeight.w600)),
                          subtitle: Text(
                            (state.connections[s] ?? false) ? 'Conectado' : 'Desconectado',
                            style: ts(13, color: C.ink3),
                          ),
                        ),
                    ],
                  ),
                ),
                const SectionHeader('Privacidade'),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  child: Column(
                    children: [
                      SwitchListTile(
                        value: state.healthConsent,
                        onChanged: state.setHealthConsent,
                        secondary: Icon(PhosphorIconsRegular.firstAid, color: C.ink2),
                        title: Text('Usar dados de saúde nas missões', style: ts(15, weight: FontWeight.w600)),
                        subtitle: Text(
                          'Guardamos só "meta cumprida em tal dia". Revogar não trava seu dinheiro.',
                          style: ts(13, color: C.ink3),
                        ),
                      ),
                      ListTile(
                        leading: Icon(PhosphorIconsRegular.downloadSimple, color: C.ink2),
                        title: Text('Baixar meus dados', style: ts(15, weight: FontWeight.w600)),
                        trailing: Icon(PhosphorIconsRegular.caretRight, color: C.ink3),
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
                const SectionHeader('Aparência'),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(PhosphorIconsRegular.palette, color: C.ink2),
                        title: Text('Tema', style: ts(15, weight: FontWeight.w600)),
                        subtitle: Text(
                          state.themeId == 'auto' ? 'Automático' : Palettes.byId(state.themeId).name,
                          style: ts(13, color: C.ink3),
                        ),
                        trailing: Icon(PhosphorIconsRegular.caretRight, color: C.ink3),
                        onTap: () => showThemeSheet(context),
                      ),
                      SwitchListTile(
                        value: state.introSound,
                        onChanged: state.setIntroSound,
                        secondary: Icon(PhosphorIconsRegular.musicNote, color: C.ink2),
                        title: Text('Som da abertura', style: ts(15, weight: FontWeight.w600)),
                      ),
                      ListTile(
                        leading: Icon(PhosphorIconsRegular.filmSlate, color: C.ink2),
                        title: Text('Ver a abertura de novo', style: ts(15, weight: FontWeight.w600)),
                        trailing: Icon(PhosphorIconsRegular.caretRight, color: C.ink3),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const IntroScreen(replay: true)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SectionHeader('Conta'),
                AppCard(
                  padding: const EdgeInsets.symmetric(vertical: Space.xs),
                  child: Column(
                    children: const [
                      _Item(icon: PhosphorIconsRegular.fingerprint, label: 'Segurança e biometria'),
                      _Item(icon: PhosphorIconsRegular.bell, label: 'Lembretes das missões'),
                      _Item(icon: PhosphorIconsRegular.question, label: 'Ajuda'),
                      _Item(icon: PhosphorIconsRegular.fileText, label: 'Termos e regras das missões'),
                    ],
                  ),
                ),
                const SizedBox(height: Space.l),
                AppCard(
                  color: C.cofreSoft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(PhosphorIconsRegular.bank, color: C.cofre),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: Text(
                          'Versão de demonstração: a conta Incentiva ainda não movimenta dinheiro de verdade. No lançamento, ela será mantida por uma instituição autorizada pelo Banco Central.',
                          style: ts(14, color: C.ink, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.l),
                if (state.signedIn)
                  OutlinedButton.icon(
                    onPressed: () => confirmSignOut(context),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), foregroundColor: C.erro),
                    icon: const Icon(PhosphorIconsRegular.signOut),
                    label: const Text('Sair da conta'),
                  )
                else ...[
                  FilledButton.icon(
                    onPressed: () async {
                      if (await showSignUpSheet(context) && context.mounted) goToApp(context);
                    },
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    icon: const Icon(PhosphorIconsRegular.userPlus),
                    label: const Text('Abrir minha conta'),
                  ),
                  const SizedBox(height: Space.s),
                  OutlinedButton.icon(
                    onPressed: () async {
                      if (await showSignInSheet(context) && context.mounted) goToApp(context);
                    },
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    icon: const Icon(PhosphorIconsRegular.signIn),
                    label: const Text('Entrar'),
                  ),
                  TextButton(onPressed: () => confirmSignOut(context), child: const Text('Voltar para a tela de entrada')),
                ],
                const SizedBox(height: Space.l),
                Center(child: Text('Incentiva BR · versão 0.6 (demonstração)', style: ts(13, color: C.ink3))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: C.ink2),
      title: Text(label, style: ts(15, weight: FontWeight.w600)),
      trailing: Icon(PhosphorIconsRegular.caretRight, color: C.ink3),
      onTap: () {},
    );
  }
}
