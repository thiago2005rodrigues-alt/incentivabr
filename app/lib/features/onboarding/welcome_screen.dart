import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/app_state.dart';
import '../../domain/cpf.dart';
import '../../theme/tokens.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../intro/intro_screen.dart';
import '../shell.dart';

/// Boas-vindas + entrada. No mockup, qualquer CPF e senha entram.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _showLogin = false;
  final _cpf = TextEditingController();
  final _pass = TextEditingController();
  bool _tried = false;

  bool get _cpfOk => Cpf.isValid(_cpf.text);
  bool get _passOk => _pass.text.length == 6;

  @override
  void dispose() {
    _cpf.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _enterWithPassword() {
    setState(() => _tried = true);
    if (_cpfOk && _passOk) _enter();
  }

  void _enter() {
    final showIntro = AppScope.of(context).showIntro;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => showIntro ? const IntroScreen() : const AppShell(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Constrained(
          maxWidth: 480,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    LogoMark(size: 40),
                    SizedBox(width: Space.s),
                    Wordmark(size: 22),
                  ],
                ),
                const Spacer(),
                if (!_showLogin) ...[
                  Text(
                    'Seu dinheiro\ntorce por você.',
                    style: ts(40, weight: FontWeight.w800, display: true, height: 1.05, letterSpacing: -0.5),
                  ),
                  const SizedBox(height: Space.l),
                  Text(
                    'Trave um valor numa missão. Cada corrida, noite bem dormida ou semana sem delivery libera uma parte de volta para você.',
                    style: tt.bodyLarge?.copyWith(color: C.ink2),
                  ),
                  const SizedBox(height: Space.xl),
                  const _HowItWorks(),
                  const Spacer(),
                  FilledButton(
                    onPressed: () => setState(() => _showLogin = true),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    child: const Text('Entrar'),
                  ),
                  const SizedBox(height: Space.s),
                  OutlinedButton(
                    onPressed: _enter,
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    child: const Text('Abrir minha conta grátis'),
                  ),
                ] else ...[
                  Text('Que bom te ver', style: ts(32, weight: FontWeight.w800, display: true)),
                  const SizedBox(height: Space.xl),
                  TextField(
                    controller: _cpf,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.username],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(11),
                      TextInputFormatter.withFunction(
                        (old, value) => TextEditingValue(
                          text: Cpf.format(value.text),
                          selection: TextSelection.collapsed(offset: Cpf.format(value.text).length),
                        ),
                      ),
                    ],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'CPF',
                      hintText: '000.000.000-00',
                      errorText: _tried && !_cpfOk ? 'Confira o CPF' : null,
                    ),
                  ),
                  const SizedBox(height: Space.m),
                  TextField(
                    controller: _pass,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.password],
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _enterWithPassword(),
                    decoration: InputDecoration(
                      labelText: 'Senha de 6 dígitos',
                      errorText: _tried && !_passOk ? 'A senha tem 6 números' : null,
                    ),
                  ),
                  const SizedBox(height: Space.s),
                  TextButton(onPressed: () {}, child: const Text('Esqueci minha senha')),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _enter,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    icon: const Icon(PhosphorIconsRegular.fingerprint),
                    label: const Text('Entrar com biometria'),
                  ),
                  const SizedBox(height: Space.s),
                  OutlinedButton(
                    onPressed: _enterWithPassword,
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    child: const Text('Entrar com senha'),
                  ),
                ],
                const SizedBox(height: Space.l),
                Text(
                  'Conta de pagamento mantida por Asaas Gestão Financeira, instituição autorizada pelo Banco Central. Mockup: nenhum dado sai do aparelho.',
                  style: tt.bodySmall,
                ),
              ],
            ),
          ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    final steps = [
      (PhosphorIconsRegular.lockSimple, C.cofre, C.cofreSoft, 'Trave R\$ 500 numa missão'),
      (PhosphorIconsRegular.personSimpleRun, C.mata, C.mataSoft, 'Corra 5 km e libere R\$ 5'),
      (PhosphorIconsRegular.plant, C.bolso, C.ipeSoft, 'Continue e cada etapa libera mais'),
    ];
    return Column(
      children: [
        for (final (icon, fg, bg, label) in steps)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                  child: Icon(icon, size: 18, color: fg),
                ),
                const SizedBox(width: Space.m),
                Expanded(child: Text(label, style: ts(15, weight: FontWeight.w600))),
              ],
            ),
          ),
      ],
    );
  }
}
