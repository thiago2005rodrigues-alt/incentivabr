import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/app_state.dart';
import '../../domain/cpf.dart';
import '../../theme/phosphor.dart';
import '../../theme/tokens.dart';
import '../../widgets/brand.dart';
import '../../widgets/mascot.dart';
import '../intro/intro_screen.dart';
import '../shell.dart';

/// Um banner da entrada. A foto fica em `assets/banners/`; enquanto ela não
/// existir, aparece a ilustração com o Jaguá (o app nunca quebra).
class _Slide {
  const _Slide(this.image, this.title, this.colors, this.mood);

  final String image;
  final String title;
  final List<Color> colors;
  final MascotMood mood;
}

const _slides = [
  _Slide('assets/banners/boas-vindas-1.jpg', 'Um passo de cada vez, e cada passo vale',
      [Color(0xFF0F5A43), Color(0xFF2FBF8A)], MascotMood.cheer),
  _Slide('assets/banners/boas-vindas-2.jpg', 'Começar o dia com sol é começar bem',
      [Color(0xFFB0740F), Color(0xFFF4B000)], MascotMood.proud),
  _Slide('assets/banners/boas-vindas-3.jpg', 'Seu dinheiro rende enquanto você se cuida',
      [Color(0xFF24457A), Color(0xFF3B8EA5)], MascotMood.happy),
  _Slide('assets/banners/boas-vindas-4.jpg', 'Todo dia é dia de escolher o lado do bem',
      [Color(0xFF5B45A8), Color(0xFF2FBF8A)], MascotMood.calm),
];

/// Entrada do app: banners rotativos, a frase da marca e os botões.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _page = PageController();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_page.hasClients || MediaQuery.of(context).disableAnimations) return;
      if (!TickerMode.of(context)) return;
      _page.animateToPage((_index + 1) % _slides.length,
          duration: const Duration(milliseconds: 700), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  void _enter() {
    final showIntro = AppScope.of(context).showIntro;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => showIntro ? const IntroScreen() : const AppShell()),
    );
  }

  Future<void> _login() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _LoginSheet(),
    );
    if (ok == true && mounted) _enter();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bannerH = (size.height * 0.44).clamp(280.0, 440.0);
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: bannerH,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PageView.builder(
                      controller: _page,
                      itemCount: _slides.length,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (context, i) => _SlideView(slide: _slides[i]),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(Space.xl, Space.m, Space.xl, 0),
                        child: Row(
                          children: [
                            const LogoMark(size: 36),
                            const SizedBox(width: Space.s),
                            const Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Wordmark(size: 21, color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: Space.s),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(PhosphorIconsRegular.shieldCheck, size: 14, color: Colors.white),
                                  const SizedBox(width: 5),
                                  Text('Segura', style: ts(12, weight: FontWeight.w600, color: Colors.white)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 16,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _slides.length; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: i == _index ? 22 : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: i == _index ? 1 : 0.5),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Align(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text.rich(
                        TextSpan(
                          style: ts(27, weight: FontWeight.w800, display: true, height: 1.18, letterSpacing: -0.4),
                          children: [
                            const TextSpan(text: 'Seu dinheiro cresce quando '),
                            TextSpan(text: 'nós cuidamos dele', style: TextStyle(color: C.mata)),
                            const TextSpan(text: ' e '),
                            TextSpan(text: 'você cuida de si mesmo', style: TextStyle(color: C.bolso)),
                            const TextSpan(text: '.'),
                          ],
                        ),
                      ),
                      const SizedBox(height: Space.m),
                      Text(
                        'Conta digital gratuita com Pix, investimentos e missões que devolvem seu dinheiro '
                        'a cada passo que você dá por você.',
                        style: ts(15.5, color: C.ink2, height: 1.45),
                      ),
                      const SizedBox(height: Space.xl),
                      FilledButton(
                        onPressed: _enter,
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                        child: const Text('Abrir minha conta grátis'),
                      ),
                      const SizedBox(height: Space.s),
                      OutlinedButton(
                        onPressed: _login,
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                        child: const Text('Já sou cliente'),
                      ),
                      const SizedBox(height: Space.xl),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(PhosphorIconsRegular.bank, size: 16, color: C.ink3),
                          const SizedBox(width: Space.s),
                          Expanded(
                            child: Text(
                              'Conta de pagamento mantida por Asaas Gestão Financeira, instituição autorizada pelo '
                              'Banco Central. Versão de demonstração: nenhum dado sai do aparelho.',
                              style: ts(12, color: C.ink3, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          slide.image,
          fit: BoxFit.cover,
          errorBuilder: (context, _, __) => _Fallback(slide: slide),
        ),
        // Degradê para o texto branco ficar legível sobre qualquer foto.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.25, 0.6, 1],
              colors: [Color(0x66000000), Color(0x00000000), Color(0x00000000), Color(0xB3000000)],
            ),
          ),
        ),
        Positioned(
          left: Space.xl,
          right: Space.xl,
          bottom: 40,
          child: Text(
            slide.title,
            style: ts(24, weight: FontWeight.w800, display: true, color: Colors.white, height: 1.15),
          ),
        ),
      ],
    );
  }
}

/// Ilustração enquanto a foto não é colocada em assets/banners.
class _Fallback extends StatelessWidget {
  const _Fallback({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: slide.colors),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -60,
            top: 40,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.10)),
            ),
          ),
          Align(
            alignment: const Alignment(0.55, -0.05),
            child: Mascot(mood: slide.mood, size: 190, alive: false),
          ),
        ],
      ),
    );
  }
}

/// Entrada de quem já é cliente: CPF e senha de 6 dígitos, ou biometria.
class _LoginSheet extends StatefulWidget {
  const _LoginSheet();

  @override
  State<_LoginSheet> createState() => _LoginSheetState();
}

class _LoginSheetState extends State<_LoginSheet> {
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

  void _withPassword() {
    setState(() => _tried = true);
    if (_cpfOk && _passOk) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.l + MediaQuery.viewInsetsOf(context).bottom),
        child: AutofillGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Mascot(mood: MascotMood.happy, size: 56, alive: false),
                  const SizedBox(width: Space.m),
                  Expanded(child: Text('Que bom te ver de novo', style: ts(24, weight: FontWeight.w800, display: true))),
                ],
              ),
              const SizedBox(height: Space.l),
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
                onSubmitted: (_) => _withPassword(),
                decoration: InputDecoration(
                  labelText: 'Senha de 6 dígitos',
                  errorText: _tried && !_passOk ? 'A senha tem 6 números' : null,
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(onPressed: () {}, child: const Text('Esqueci minha senha')),
              ),
              const SizedBox(height: Space.s),
              FilledButton(
                onPressed: _withPassword,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                child: const Text('Entrar'),
              ),
              const SizedBox(height: Space.s),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(true),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                icon: const Icon(PhosphorIconsRegular.fingerprint),
                label: const Text('Entrar com biometria'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
