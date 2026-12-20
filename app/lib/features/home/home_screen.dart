import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../data/app_state.dart';
import '../../data/open_finance.dart';
import '../../domain/reminders.dart';
import '../../domain/money.dart';
import '../../theme/phosphor.dart';
import '../../theme/tokens.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/duo_icon.dart';
import '../../widgets/mascot.dart';
import '../banks/bank_widgets.dart';
import '../banks/bills_screen.dart';
import '../open_finance/open_finance_screen.dart';
import '../profile/profile_screen.dart';
import '../insights/insights_screen.dart';
import '../menu/menu_sheet.dart';
import '../menu/theme_sheet.dart';
import '../pix/pix_screen.dart';
import '../statement/statement_screen.dart';

/// Início: topo com a marca e o saldo, ações rápidas, banners rotativos,
/// a vida financeira e as últimas movimentações.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onGoTo});

  final ValueChanged<int> onGoTo;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _Header(onGoTo: onGoTo),
        Transform.translate(
          offset: const Offset(0, -34),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.l),
            child: Constrained(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FadeSlideIn(delay: const Duration(milliseconds: 80), child: _QuickActions(onGoTo: onGoTo)),
                  const SizedBox(height: Space.l),
                  if (state.alerts.isNotEmpty) ...[
                    FadeSlideIn(delay: const Duration(milliseconds: 120), child: _PriorityBill(bill: state.alerts.first)),
                    const SizedBox(height: Space.l),
                  ],
                  FadeSlideIn(delay: const Duration(milliseconds: 160), child: _Banners(onGoTo: onGoTo)),
                  if (state.linkedBanks.isNotEmpty) ...[
                    const SectionHeader('Seus bancos'),
                    _BanksSummary(onGoTo: onGoTo),
                  ],
                  if (state.investedTotalCents == 0 && state.avoided.isEmpty) ...[
                    const SectionHeader('Primeiros passos'),
                    FadeSlideIn(delay: const Duration(milliseconds: 200), child: _FirstSteps(onGoTo: onGoTo)),
                  ],
                  const SectionHeader('Sua vida financeira'),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 220),
                    child: Row(
                      children: [
                        Expanded(
                          child: _MiniCard(
                            icon: PhosphorIconsDuotone.chartLineUp,
                            color: C.mata,
                            bg: C.mataSoft,
                            title: 'Investido',
                            value: state.money(state.investedTotalCents),
                            hint: state.investStreakMonths > 0 ? '${state.investStreakMonths} meses seguidos' : 'Comece com R\$ 1',
                            onTap: () => onGoTo(Tabs.invest),
                          ),
                        ),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: _MiniCard(
                            icon: PhosphorIconsDuotone.shieldCheck,
                            color: C.cofre,
                            bg: C.cofreSoft,
                            title: 'Você segurou',
                            value: state.money(state.avoidedTotalCents),
                            hint: state.avoided.isEmpty ? 'Pense duas vezes no Pix' : 'Ver meus gastos',
                            onTap: () => push(const InsightsScreen()),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SectionHeader('Últimas movimentações', action: 'Ver extrato', onAction: () => push(const StatementScreen())),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 280),
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
                      child: Column(
                        children: [
                          for (final (i, t) in state.transactions.take(5).indexed) ...[
                            if (i > 0) Divider(height: 1, color: C.line.withValues(alpha: 0.6)),
                            TxTile(t),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(PhosphorIconsRegular.shieldCheck, size: 15, color: C.ink3),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Conta protegida · Parceiro autorizado pelo Banco Central',
                            style: ts(12, color: C.ink3),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- topo

/// Faixa de marca no topo: menu, saudação, olho, avisos e o saldo.
class _Header extends StatelessWidget {
  const _Header({required this.onGoTo});

  final ValueChanged<int> onGoTo;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final p = C.palette;
    // Tons do topo: sempre escuros, para o saldo branco ter contraste máximo.
    final top = p.dark ? const Color(0xFF0E2A20) : Color.lerp(p.mata, Colors.black, 0.28)!;
    final bottom = p.dark ? const Color(0xFF12382B) : p.mata;
    const onTop = Colors.white;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [top, bottom]),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Stack(
        children: [
          // Desenho de fundo: arcos suaves que lembram moedas empilhadas.
          Positioned.fill(child: CustomPaint(painter: _HeaderArt(color: Colors.white.withValues(alpha: 0.06)))),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Space.s, Space.xs, Space.s, 58),
              child: Constrained(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Menu',
                          onPressed: () => showAppMenu(context, onGoTo),
                          icon: const Icon(PhosphorIconsRegular.list, color: onTop),
                        ),
                        Tooltip(
                          message: 'Perfil',
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.of(context)
                                .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen())),
                            child: Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                              ),
                              child: Text(state.userInitials, style: ts(13, weight: FontWeight.w800, color: onTop)),
                            ),
                          ),
                        ),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Olá, ${state.userName}', style: ts(17, weight: FontWeight.w700, color: onTop)),
                              Text(_greeting(), style: ts(12.5, color: onTop.withValues(alpha: 0.75))),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: state.hideValues ? 'Mostrar valores' : 'Esconder valores',
                          onPressed: state.toggleHideValues,
                          icon: Icon(state.hideValues ? PhosphorIconsRegular.eyeSlash : PhosphorIconsRegular.eye, color: onTop),
                        ),
                        IconButton(
                          tooltip: 'Notificações',
                          onPressed: () => _showNotifications(context),
                          icon: state.urgentAlertCount > 0
                              ? Badge(
                                  label: Text('${state.urgentAlertCount}'),
                                  backgroundColor: p.erro,
                                  child: const Icon(PhosphorIconsRegular.bell, color: onTop),
                                )
                              : Badge(
                                  smallSize: 8,
                                  backgroundColor: p.ipe,
                                  child: const Icon(PhosphorIconsRegular.bell, color: onTop),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Space.l),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.m),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Saldo em conta', style: ts(13.5, weight: FontWeight.w500, color: onTop.withValues(alpha: 0.8))),
                          const SizedBox(height: 2),
                          Semantics(
                            label: 'Saldo em conta',
                            child: state.hideValues
                                ? Text('R\$ ••••••', style: ts(36, weight: FontWeight.w700, display: true, color: onTop))
                                : CountUp(
                                    cents: state.balanceCents,
                                    format: formatBRL,
                                    style: ts(36, weight: FontWeight.w700, display: true, tabular: true, color: onTop, letterSpacing: -0.6),
                                  ),
                          ),
                          const SizedBox(height: Space.s),
                          Wrap(
                            spacing: Space.s,
                            runSpacing: Space.xs,
                            children: [
                              if (state.investedYieldCents > 0)
                                _HeaderChip(
                                  icon: PhosphorIconsRegular.trendUp,
                                  text: '${state.money(state.investedYieldCents)} rendidos',
                                ),
                              if (state.lockedTotalCents + state.releasedAvailableCents > 0)
                                _HeaderChip(
                                  icon: PhosphorIconsRegular.lockSimple,
                                  text: '${state.money(state.lockedTotalCents + state.releasedAvailableCents)} em missões',
                                ),
                              if (state.investedTotalCents == 0 && state.lockedTotalCents == 0)
                                const _HeaderChip(icon: PhosphorIconsRegular.sparkle, text: 'Conta nova, tudo pronto'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _greeting() {
    final h = DateTime.now().hour;
    final hello = h < 12 ? 'Bom dia' : (h < 18 ? 'Boa tarde' : 'Boa noite');
    const lines = [
      'pequenos passos mudam tudo',
      'seu futuro agradece',
      'constância vence pressa',
      'um dia de cada vez',
      'orgulho de quem não desiste',
    ];
    return '$hello · ${lines[DateTime.now().weekday % lines.length]}';
  }

  void _showNotifications(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Notificações', style: ts(20, weight: FontWeight.w800, display: true)),
            const SizedBox(height: Space.m),
            if (AppScope.of(context).alerts.isNotEmpty) ...[
              Text('Contas por prioridade', style: ts(13, weight: FontWeight.w700, color: C.ink3)),
              const SizedBox(height: Space.xs),
              for (final b in AppScope.of(context).alerts.take(3))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: UrgencyPill(bill: b, today: AppScope.of(context).now, showTitle: true),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () {
                    final nav = Navigator.of(context);
                    nav.pop();
                    nav.push(MaterialPageRoute<void>(builder: (_) => const BillsScreen()));
                  },
                  child: const Text('Ver todas as contas'),
                ),
              ),
              Divider(color: C.line),
            ],
            for (final (icon, color, title, body) in AppScope.of(context).demo ? [
              (PhosphorIconsDuotone.flowerLotus, C.mente, 'Meditação de hoje confirmada', 'R\$ 6,00 liberados na sua missão.'),
              (PhosphorIconsDuotone.chartLineUp, C.mata, 'Seu investimento rendeu', 'Sua reserva rendeu R\$ 18,40 este mês.'),
              (PhosphorIconsDuotone.shieldCheck, C.cofre, 'Você segurou um gasto', 'R\$ 14,00 que ficaram com você ontem.'),
            ] : [
              (PhosphorIconsDuotone.sparkle, C.mata, 'Boas-vindas ao Incentiva BR', 'Sua conta está aberta e pronta para usar.'),
              (PhosphorIconsDuotone.pixLogo, C.cofre, 'Pix recebido', 'R\$ 500,00 do seu primeiro depósito.'),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBubble(icon, color: color, background: color.withValues(alpha: 0.12), size: 42, iconSize: 22),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: ts(15, weight: FontWeight.w700)),
                          Text(body, style: ts(13.5, color: C.ink2)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(12.5, weight: FontWeight.w600, color: Colors.white, tabular: true),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderArt extends CustomPainter {
  const _HeaderArt({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final c = Offset(size.width * 0.92, size.height * 0.18);
    for (var i = 1; i <= 6; i++) {
      canvas.drawCircle(c, 38.0 * i, paint);
    }
    canvas.drawCircle(Offset(size.width * 0.05, size.height * 1.05), 120, paint..strokeWidth = 18);
  }

  @override
  bool shouldRepaint(covariant _HeaderArt old) => old.color != color;
}

// ---------------------------------------------------------------- ações

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onGoTo});

  final ValueChanged<int> onGoTo;

  @override
  Widget build(BuildContext context) {
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    final items = <(IconData, String, VoidCallback)>[
      (PhosphorIconsDuotone.pixLogo, 'Pix', () => onGoTo(Tabs.pix)),
      (PhosphorIconsDuotone.qrCode, 'Receber', () => push(const PixReceiveScreen())),
      (PhosphorIconsDuotone.chartPieSlice, 'Meus gastos', () => push(const InsightsScreen())),
      (PhosphorIconsDuotone.piggyBank, 'Investir', () => onGoTo(Tabs.invest)),
      (PhosphorIconsDuotone.receipt, 'Extrato', () => push(const StatementScreen())),
    ];
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: Space.l, horizontal: Space.s),
      child: Row(
        children: [
          for (final (icon, label, onTap) in items)
            Expanded(
              child: Semantics(
                button: true,
                label: label,
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      children: [
                        IconBubble(icon, color: C.mata, background: C.mataSoft, size: 50, iconSize: 25),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(label, style: ts(12.5, weight: FontWeight.w600), maxLines: 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- banners

class _BannerData {
  const _BannerData({
    required this.title,
    required this.body,
    required this.cta,
    required this.icon,
    required this.colors,
    required this.onTap,
  });

  final String title;
  final String body;
  final String cta;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;
}

/// Banners que giram sozinhos a cada 6 segundos (param quando a pessoa toca,
/// quando a tela não está visível ou com "reduzir movimento").
class _Banners extends StatefulWidget {
  const _Banners({required this.onGoTo});

  final ValueChanged<int> onGoTo;

  @override
  State<_Banners> createState() => _BannersState();
}

class _BannersState extends State<_Banners> {
  final _page = PageController();
  Timer? _timer;
  int _index = 0;
  bool _userHolding = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) => _next());
  }

  void _next() {
    if (!mounted || _userHolding || !_page.hasClients) return;
    if (!TickerMode.of(context) || MediaQuery.of(context).disableAnimations) return;
    final n = (_index + 1) % 4;
    _page.animateToPage(n, duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    final banners = [
      _BannerData(
        title: 'Seu dinheiro rende desde o primeiro real',
        body: 'Reserva de emergência com resgate todo dia.',
        cta: 'Começar a investir',
        icon: PhosphorIconsDuotone.plant,
        colors: const [Color(0xFF0F5A43), Color(0xFF1C8A64)],
        onTap: () => widget.onGoTo(Tabs.invest),
      ),
      _BannerData(
        title: 'Pense duas vezes, guarde mais',
        body: 'Veja para onde seu dinheiro foi e quanto você já segurou.',
        cta: 'Ver meus gastos',
        icon: PhosphorIconsDuotone.chartPieSlice,
        colors: const [Color(0xFF24457A), Color(0xFF3B66AD)],
        onTap: () => push(const InsightsScreen()),
      ),
      _BannerData(
        title: 'Quanto você terá em 10 anos?',
        body: 'Simule seu futuro com aportes de todo mês.',
        cta: 'Abrir simulador',
        icon: PhosphorIconsDuotone.rocketLaunch,
        colors: const [Color(0xFF5B45A8), Color(0xFF7D66CF)],
        onTap: () => widget.onGoTo(Tabs.invest),
      ),
      _BannerData(
        title: 'Do seu jeito, de dia ou de noite',
        body: 'Temas claro, escuro e alto contraste.',
        cta: 'Escolher tema',
        icon: PhosphorIconsDuotone.palette,
        colors: const [Color(0xFF7A4A00), Color(0xFFB0740F)],
        onTap: () => showThemeSheet(context),
      ),
    ];
    return Column(
      children: [
        SizedBox(
          height: 150,
          child: Listener(
            onPointerDown: (_) => _userHolding = true,
            onPointerUp: (_) => _userHolding = false,
            onPointerCancel: (_) => _userHolding = false,
            child: PageView.builder(
              controller: _page,
              itemCount: banners.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => _BannerCard(data: banners[i]),
            ),
          ),
        ),
        const SizedBox(height: Space.s),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < banners.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _index ? C.mata : C.line,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({required this.data});

  final _BannerData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        borderRadius: BorderRadius.circular(Radii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: data.onTap,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: data.colors),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -26,
                  bottom: -26,
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.10)),
                  ),
                ),
                Positioned(
                  right: 22,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Transform.rotate(
                      angle: -math.pi / 18,
                      child: DuoIcon(data.icon, color: Colors.white, size: 64, fillOpacity: 0.3),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.l, Space.l, 116, Space.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ts(17, weight: FontWeight.w800, display: true, color: Colors.white, height: 1.15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ts(13, color: Colors.white.withValues(alpha: 0.88), height: 1.3),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              data.cta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ts(13.5, weight: FontWeight.w700, color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(PhosphorIconsRegular.arrowRight, size: 16, color: Colors.white),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- cartões

class _MiniCard extends StatelessWidget {
  const _MiniCard({
    required this.icon,
    required this.color,
    required this.bg,
    required this.title,
    required this.value,
    required this.hint,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final String title;
  final String value;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBubble(icon, color: color, background: bg, size: 38, iconSize: 20),
              const Spacer(),
              Icon(PhosphorIconsRegular.caretRight, size: 16, color: C.ink3),
            ],
          ),
          const SizedBox(height: Space.m),
          Text(title, style: ts(13, color: C.ink3)),
          Text(value, style: ts(18, weight: FontWeight.w800, tabular: true), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(hint, style: ts(12.5, weight: FontWeight.w600, color: color), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

/// Checklist da conta nova, com o Juba. Some quando a pessoa começa a usar.
class _FirstSteps extends StatelessWidget {
  const _FirstSteps({required this.onGoTo});

  final ValueChanged<int> onGoTo;

  @override
  Widget build(BuildContext context) {
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    final steps = <(IconData, String, String, VoidCallback)>[
      (PhosphorIconsDuotone.piggyBank, 'Faça seu primeiro investimento', 'A partir de R\$ 1, com resgate todo dia',
          () => onGoTo(Tabs.invest)),
      (PhosphorIconsDuotone.bank, 'Conecte seus outros bancos', 'Todos os bancos num gráfico só, com avisos de contas',
          () => push(const OpenFinanceScreen())),
      (PhosphorIconsDuotone.chartPieSlice, 'Conheça Meus gastos', 'Saiba para onde vai cada real', () => push(const InsightsScreen())),
      (PhosphorIconsDuotone.palette, 'Deixe do seu jeito', 'Tema claro, escuro ou alto contraste', () => showThemeSheet(context)),
    ];
    return AppCard(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, Space.s),
      child: Column(
        children: [
          Row(
            children: [
              const Mascot(mood: MascotMood.cheer, size: 72),
              const SizedBox(width: Space.m),
              Expanded(
                child: Text(
                  'Eu sou o Juba! Vou andar com você. Bora dar os primeiros passos?',
                  style: ts(15, weight: FontWeight.w600, height: 1.35),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s),
          for (final (i, (icon, title, sub, onTap)) in steps.indexed) ...[
            if (i > 0) Divider(height: 1, color: C.line.withValues(alpha: 0.6)),
            InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.m),
                child: Row(
                  children: [
                    IconBubble(icon, color: C.mata, background: C.mataSoft, size: 40, iconSize: 21),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: ts(15, weight: FontWeight.w700)),
                          Text(sub, style: ts(13, color: C.ink3)),
                        ],
                      ),
                    ),
                    Icon(PhosphorIconsRegular.caretRight, size: 16, color: C.ink3),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A conta mais urgente de todos os bancos, sempre no topo da Início.
class _PriorityBill extends StatelessWidget {
  const _PriorityBill({required this.bill});

  final Bill bill;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final late = Reminders.urgency(bill, state.now) == 2;
    final accent = late ? C.erro : C.bolso;
    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => showBillSheet(context, bill),
        child: Container(
          padding: const EdgeInsets.all(Space.l),
          decoration: BoxDecoration(border: Border(left: BorderSide(color: accent, width: 4))),
          child: Row(
            children: [
              DuoIcon(late ? PhosphorIconsDuotone.warningCircle : PhosphorIconsDuotone.bellRinging, color: accent, size: 28),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(late ? 'Conta atrasada' : 'Conta chegando', style: ts(12.5, weight: FontWeight.w700, color: accent)),
                    Text(
                      '${bill.title} · ${BankInfo.byId(bill.bankId).label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(15, weight: FontWeight.w700),
                    ),
                    Text(Reminders.status(bill, state.now), style: ts(13, color: C.ink2)),
                  ],
                ),
              ),
              const SizedBox(width: Space.s),
              Text(state.money(bill.amountCents), style: ts(15, weight: FontWeight.w800, tabular: true)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Resumo dos bancos conectados: total e uma barra com a fatia de cada um.
class _BanksSummary extends StatelessWidget {
  const _BanksSummary({required this.onGoTo});

  final ValueChanged<int> onGoTo;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final parts = <(Color, int)>[
      (BankInfo.incentiva.colorOn(C.palette.dark), state.balanceCents),
      for (final lb in state.linkedBanks) (lb.bank.colorOn(C.palette.dark), lb.balanceCents),
    ];
    final total = parts.fold<int>(0, (s, e) => s + math.max(0, e.$2));
    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => onGoTo(Tabs.banks),
        child: Padding(
          padding: const EdgeInsets.all(Space.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Saldo somado', style: ts(13, color: C.ink3))),
                  Icon(PhosphorIconsRegular.caretRight, size: 16, color: C.ink3),
                ],
              ),
              Text(state.money(state.consolidatedBalanceCents), style: ts(24, weight: FontWeight.w800, display: true, tabular: true)),
              const SizedBox(height: Space.m),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: SizedBox(
                  height: 8,
                  child: Row(
                    children: [
                      for (final (color, cents) in parts)
                        if (cents > 0 && total > 0) Expanded(flex: math.max(1, cents * 1000 ~/ total), child: ColoredBox(color: color)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Space.m),
              Wrap(
                spacing: Space.s,
                runSpacing: Space.xs,
                children: [
                  BankChip(bank: BankInfo.incentiva),
                  for (final lb in state.linkedBanks) BankChip(bank: lb.bank),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
