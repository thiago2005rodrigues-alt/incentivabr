import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/money.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../intro/intro_screen.dart';
import '../menu/theme_sheet.dart';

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
                        child: Text('AB', style: ts(18, weight: FontWeight.w800, color: C.mata, display: true)),
                      ),
                      const SizedBox(width: Space.l),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(state.userFullName, style: ts(18, weight: FontWeight.w700)),
                            Text('CPF ${state.userCpfMasked}', style: ts(14, color: C.ink3)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.m),
                AppCard(
                  color: C.mataSoft,
                  child: Row(
                    children: [
                      Icon(Icons.favorite_rounded, color: C.mata),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: Text(
                          'Você já liberou ${formatBRL(state.releasedAllTimeCents)} cuidando do corpo, da mente e do bolso.',
                          style: ts(15, weight: FontWeight.w600),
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
                        secondary: Icon(Icons.health_and_safety_outlined, color: C.ink2),
                        title: Text('Usar dados de saúde nas missões', style: ts(15, weight: FontWeight.w600)),
                        subtitle: Text(
                          'Guardamos só "meta cumprida em tal dia". Revogar não trava seu dinheiro.',
                          style: ts(13, color: C.ink3),
                        ),
                      ),
                      ListTile(
                        leading: Icon(Icons.download_outlined, color: C.ink2),
                        title: Text('Baixar meus dados', style: ts(15, weight: FontWeight.w600)),
                        trailing: Icon(Icons.chevron_right_rounded, color: C.ink3),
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
                        leading: Icon(Icons.palette_outlined, color: C.ink2),
                        title: Text('Tema', style: ts(15, weight: FontWeight.w600)),
                        subtitle: Text(
                          state.themeId == 'auto' ? 'Automático' : Palettes.byId(state.themeId).name,
                          style: ts(13, color: C.ink3),
                        ),
                        trailing: Icon(Icons.chevron_right_rounded, color: C.ink3),
                        onTap: () => showThemeSheet(context),
                      ),
                      SwitchListTile(
                        value: state.introSound,
                        onChanged: state.setIntroSound,
                        secondary: Icon(Icons.music_note_outlined, color: C.ink2),
                        title: Text('Som da abertura', style: ts(15, weight: FontWeight.w600)),
                      ),
                      ListTile(
                        leading: Icon(Icons.movie_filter_outlined, color: C.ink2),
                        title: Text('Ver a abertura de novo', style: ts(15, weight: FontWeight.w600)),
                        trailing: Icon(Icons.chevron_right_rounded, color: C.ink3),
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
                      _Item(icon: Icons.fingerprint_rounded, label: 'Segurança e biometria'),
                      _Item(icon: Icons.notifications_none_rounded, label: 'Lembretes das missões'),
                      _Item(icon: Icons.help_outline_rounded, label: 'Ajuda'),
                      _Item(icon: Icons.description_outlined, label: 'Termos e regras das missões'),
                    ],
                  ),
                ),
                const SizedBox(height: Space.l),
                AppCard(
                  color: C.cofreSoft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.account_balance_outlined, color: C.cofre),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: Text(
                          'Sua conta de pagamento é mantida por ${state.partnerName}, instituição autorizada pelo Banco Central. O Incentiva BR é o aplicativo de acesso.',
                          style: ts(14, color: C.ink, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.l),
                Center(child: Text('Incentiva BR · mockup v0.2', style: ts(13, color: C.ink3))),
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
      trailing: Icon(Icons.chevron_right_rounded, color: C.ink3),
      onTap: () {},
    );
  }
}
