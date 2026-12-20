import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../services/prefs.dart';
import '../../theme/phosphor.dart';
import '../../theme/tokens.dart';
import '../../widgets/brand.dart';
import '../../widgets/duo_icon.dart';
import '../../widgets/mac_window.dart';
import '../../widgets/mascot.dart';
import '../intro/intro_screen.dart';
import '../shell.dart';
import 'auth_sheets.dart';

/// Um banner da entrada. A foto fica em `assets/banners/`; enquanto ela não
/// existir, aparece a ilustração com o Juba (o app nunca quebra).
class _Slide {
  const _Slide(this.image, this.title, this.colors, this.mood);

  final String image;
  final String title;
  final List<Color> colors;
  final MascotMood mood;
}

// Só verdes da marca: a cor fica com as fotos.
const _slides = [
  _Slide('assets/banners/boas-vindas-1.jpg', 'Um passo de cada vez, e cada passo vale',
      [Color(0xFF0B4433), Color(0xFF1C8A63)], MascotMood.cheer),
  _Slide('assets/banners/boas-vindas-2.jpg', 'Começar o dia com sol é começar bem',
      [Color(0xFF0F5A43), Color(0xFF2FBF8A)], MascotMood.proud),
  _Slide('assets/banners/boas-vindas-3.jpg', 'Seu dinheiro rende enquanto você se cuida',
      [Color(0xFF0B3B2C), Color(0xFF0F5A43)], MascotMood.happy),
  _Slide('assets/banners/boas-vindas-4.jpg', 'Todo dia é dia de escolher o lado do bem',
      [Color(0xFF123A2D), Color(0xFF1C8A63)], MascotMood.calm),
];

/// Entrada do app: banners rotativos, a frase da marca, os benefícios em
/// "janelas" e os botões de abrir conta, entrar ou explorar.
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
    if (!AssetsIndex.loaded) AssetsIndex.load().then((_) => mounted ? setState(() {}) : null);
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

  /// Entra no app (depois de abrir conta, de entrar, ou como visitante).
  void _enter() {
    final showIntro = AppScope.of(context).showIntro;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => showIntro ? const IntroScreen() : const AppShell()),
    );
  }

  Future<void> _signUp() async {
    if (await showSignUpSheet(context) && mounted) _enter();
  }

  Future<void> _signIn() async {
    if (await showSignInSheet(context) && mounted) _enter();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bannerH = (size.height * 0.40).clamp(260.0, 420.0);
    final online = AppScope.of(context).backend.online;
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
                  padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, 0),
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
                        'Conta digital com Pix, investimentos, todos os seus bancos num gráfico e missões '
                        'que devolvem seu dinheiro a cada passo que você dá por você.',
                        style: ts(15.5, color: C.ink2, height: 1.45),
                      ),
                      const SizedBox(height: Space.xl),
                      FilledButton(
                        onPressed: online ? _signUp : null,
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                        child: const Text('Abrir minha conta grátis'),
                      ),
                      const SizedBox(height: Space.s),
                      OutlinedButton(
                        onPressed: online ? _signIn : null,
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                        child: const Text('Já tenho conta: entrar'),
                      ),
                      const SizedBox(height: Space.xs),
                      TextButton.icon(
                        onPressed: _enter,
                        icon: const Icon(PhosphorIconsRegular.compass, size: 18),
                        label: const Text('Explorar sem conta'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: Space.l),
            const _BenefitWindows(),
            Align(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Space.xl, Space.l, Space.xl, Space.xl),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(PhosphorIconsRegular.info, size: 16, color: C.ink3),
                      const SizedBox(width: Space.s),
                      Expanded(
                        child: Text(
                          'Versão de demonstração: a conta Incentiva ainda não movimenta dinheiro de verdade. '
                          'Seu CPF é guardado só como código protegido, e a senha nunca fica com a gente.',
                          style: ts(12, color: C.ink3, height: 1.4),
                        ),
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

/// Os benefícios como janelas do Mac, passando sozinhas (dá para arrastar).
class _BenefitWindows extends StatefulWidget {
  const _BenefitWindows();

  @override
  State<_BenefitWindows> createState() => _BenefitWindowsState();
}

class _BenefitWindowsState extends State<_BenefitWindows> {
  PageController? _ctrl;
  double _fraction = 0;
  Timer? _timer;
  int _i = 0;

  static const _count = 5;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final w = MediaQuery.sizeOf(context).width;
    final f = (340 / w).clamp(0.3, 0.88);
    if (_ctrl == null || (f - _fraction).abs() > 0.02) {
      _ctrl?.dispose();
      _fraction = f;
      _ctrl = PageController(viewportFraction: f, initialPage: _i);
    }
    _timer ??= Timer.periodic(const Duration(seconds: 4), (_) {
      final c = _ctrl;
      if (!mounted || c == null || !c.hasClients || MediaQuery.of(context).disableAnimations) return;
      if (!TickerMode.of(context)) return;
      c.animateToPage((_i + 1) % _count, duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final windows = <Widget>[
      _Benefit(
        app: 'Missões',
        icon: PhosphorIconsDuotone.flag,
        title: 'Missões que pagam você',
        text: 'Trave um valor, cumpra cada etapa e o dinheiro volta liberado.',
        demo: const _MiniMission(),
      ),
      _Benefit(
        app: 'Bancos',
        icon: PhosphorIconsDuotone.bank,
        title: 'Todos os bancos num gráfico',
        text: 'Cada banco com a sua cor, pelo Open Finance. Sem pedir senha.',
        demo: const SizedBox(height: 56, child: CustomPaint(painter: _MiniLines(), size: Size.infinite)),
      ),
      _Benefit(
        app: 'Contas',
        icon: PhosphorIconsDuotone.bellRinging,
        title: 'Avisos antes de vencer',
        text: 'Contas maiores avisam até 1 mês antes. Atrasou, a gente insiste.',
        demo: const _MiniBills(),
      ),
      _Benefit(
        app: 'Pix',
        icon: PhosphorIconsDuotone.pixLogo,
        title: 'O Pix pergunta antes',
        text: 'Mercado? Cigarro? Uma pausa de segundos evita o gasto de impulso.',
        demo: const _MiniChips(),
      ),
      _Benefit(
        app: 'Investir',
        icon: PhosphorIconsDuotone.piggyBank,
        title: 'Rende desde R\$ 1',
        text: 'Reserva com resgate todo dia. Pouco por mês já muda o ano.',
        demo: const _MiniGrowth(),
      ),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.xl),
          child: Text('Tudo aberto para você', style: ts(17, weight: FontWeight.w800, display: true)),
        ),
        const SizedBox(height: Space.s),
        SizedBox(
          height: 262,
          child: PageView.builder(
            controller: _ctrl,
            itemCount: _count,
            padEnds: false,
            onPageChanged: (i) => setState(() => _i = i),
            itemBuilder: (context, i) => Padding(
              padding: EdgeInsets.fromLTRB(i == 0 ? Space.xl : Space.s, Space.s, Space.s, 28),
              child: AnimatedScale(
                scale: i == _i ? 1 : 0.96,
                duration: const Duration(milliseconds: 300),
                child: windows[i],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.app, required this.icon, required this.title, required this.text, required this.demo});

  final String app;
  final IconData icon;
  final String title;
  final String text;
  final Widget demo;

  @override
  Widget build(BuildContext context) {
    return MacWindow(
      expand: true,
      title: 'Incentiva BR — $app',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBubble(icon, color: C.mata, background: C.mataSoft, size: 34, iconSize: 19),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(15.5, weight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(13, color: C.ink2, height: 1.35)),
          const Spacer(),
          demo,
        ],
      ),
    );
  }
}

class _MiniMission extends StatelessWidget {
  const _MiniMission();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < 6; i++)
              Expanded(
                child: Container(
                  height: 8,
                  margin: EdgeInsets.only(right: i < 5 ? 4 : 0),
                  decoration: BoxDecoration(color: i < 3 ? C.mata : C.line, borderRadius: BorderRadius.circular(99)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: Text('Correr 5 km · etapa 3 de 6', style: ts(12, color: C.ink3))),
            Text('+R\$ 9,00', style: ts(13, weight: FontWeight.w800, color: C.mata)),
          ],
        ),
      ],
    );
  }
}

class _MiniLines extends CustomPainter {
  const _MiniLines();

  static const _series = [
    (Color(0xFF820AD1), [0.55, 0.5, 0.58, 0.4, 0.45, 0.3, 0.25]),
    (Color(0xFFF2B700), [0.75, 0.7, 0.72, 0.62, 0.6, 0.55, 0.5]),
    (Color(0xFFEC0000), [0.9, 0.88, 0.85, 0.86, 0.8, 0.82, 0.78]),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (color, ys) in _series) {
      final p = Path();
      for (var i = 0; i < ys.length; i++) {
        final o = Offset(size.width * i / (ys.length - 1), size.height * ys[i]);
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(
        p,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(Offset(size.width, size.height * ys.last), 3.5, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniLines oldDelegate) => false;
}

class _MiniBills extends StatelessWidget {
  const _MiniBills();

  @override
  Widget build(BuildContext context) {
    Widget pill(String t, Color fg, Color bg) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
          child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12, weight: FontWeight.w700, color: fg)),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        pill('Luz: atrasada há 2 dias', C.erro, C.erro.withValues(alpha: 0.12)),
        const SizedBox(height: 6),
        pill('Fatura: vence em 7 dias', C.bolso, C.ipeSoft),
      ],
    );
  }
}

class _MiniChips extends StatelessWidget {
  const _MiniChips();

  @override
  Widget build(BuildContext context) {
    Widget chip(String t, bool on) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: on ? C.mataSoft : C.bg,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: on ? C.mata : C.line),
          ),
          child: Text(t, style: ts(12, weight: FontWeight.w700, color: on ? C.mata : C.ink2)),
        );
    return Wrap(spacing: 6, runSpacing: 6, children: [chip('Mercado', true), chip('Cigarro', false), chip('Lazer', false)]);
  }
}

class _MiniGrowth extends StatelessWidget {
  const _MiniGrowth();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final h in const [14.0, 20.0, 24.0, 31.0, 38.0, 46.0])
          Container(
            width: 14,
            height: h,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(color: C.mata.withValues(alpha: 0.35 + h / 100), borderRadius: BorderRadius.circular(4)),
          ),
        const Spacer(),
        Text('+R\$ 18,40\nno mês', textAlign: TextAlign.right, style: ts(12.5, weight: FontWeight.w800, color: C.mata)),
      ],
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
        if (AssetsIndex.has(slide.image))
          Image.asset(
            slide.image,
            fit: BoxFit.cover,
            errorBuilder: (context, _, __) => _Fallback(slide: slide),
          )
        else
          _Fallback(slide: slide),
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
