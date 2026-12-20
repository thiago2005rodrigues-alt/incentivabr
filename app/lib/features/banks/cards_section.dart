import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/open_finance.dart';
import '../../theme/phosphor.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import 'bank_widgets.dart';

/// Proporção de um cartão de verdade (ISO/IEC 7810 ID-1: 85,6 × 53,98 mm).
const kCardRatio = 85.6 / 53.98;

/// A frente do cartão: cor do banco, selo com o nome do banco, chip,
/// aproximação, final do número e o nome do titular.
///
/// O app não reproduz logotipos de bancos nem de bandeiras: o banco aparece
/// com o nome e a cor; a bandeira, escrita.
class CardFace extends StatelessWidget {
  const CardFace({super.key, required this.card, this.width = 320, this.selected = false});

  final CardAccount card;
  final double width;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final bank = card.bank;
    final base = bank.color;
    final light = base.computeLuminance() > 0.45;
    final ink = light ? const Color(0xFF15120A) : Colors.white;
    final soft = ink.withValues(alpha: 0.72);
    final h = width / kCardRatio;
    final u = width / 320; // escala dos textos
    return Semantics(
      label: 'Cartão ${bank.name} final ${card.last4}, titular ${card.holderName}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: width,
        height: h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18 * u),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(base, Colors.white, light ? 0.18 : 0.08)!,
              base,
              Color.lerp(base, Colors.black, light ? 0.18 : 0.38)!,
            ],
            stops: const [0, 0.5, 1],
          ),
          boxShadow: [
            BoxShadow(
              color: Color.lerp(base, Colors.black, 0.5)!.withValues(alpha: selected ? 0.45 : 0.25),
              blurRadius: selected ? 22 : 12,
              offset: Offset(0, selected ? 12 : 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Brilho e curvas sutis (dá profundidade sem imagem).
            Positioned(
              right: -width * 0.25,
              top: -h * 0.55,
              child: Container(
                width: width * 0.85,
                height: width * 0.85,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: light ? 0.16 : 0.07)),
              ),
            ),
            Positioned(
              left: -width * 0.3,
              bottom: -h * 0.9,
              child: Container(
                width: width * 0.9,
                height: width * 0.9,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withValues(alpha: light ? 0.05 : 0.10)),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(18 * u, 16 * u, 18 * u, 14 * u),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _BankSeal(bank: bank, size: 26 * u, light: light),
                      SizedBox(width: 8 * u),
                      Expanded(
                        child: Text(
                          bank.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(15 * u, weight: FontWeight.w800, color: ink, display: true),
                        ),
                      ),
                      if (card.level != null)
                        Text(card.level!, style: ts(11.5 * u, weight: FontWeight.w600, color: soft, letterSpacing: 0.6)),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      SizedBox(width: 38 * u, height: 29 * u, child: const CustomPaint(painter: _ChipPainter())),
                      SizedBox(width: 10 * u),
                      Icon(PhosphorIconsRegular.contactlessPayment, color: soft, size: 22 * u),
                    ],
                  ),
                  SizedBox(height: 10 * u),
                  Text(
                    '••••  ••••  ••••  ${card.last4}',
                    style: ts(16.5 * u, weight: FontWeight.w600, color: ink, tabular: true, letterSpacing: 1.2),
                  ),
                  SizedBox(height: 8 * u),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('TITULAR', style: ts(8.5 * u, weight: FontWeight.w700, color: soft, letterSpacing: 1.2)),
                            Text(
                              card.holderName.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ts(12.5 * u, weight: FontWeight.w700, color: ink, letterSpacing: 0.8),
                            ),
                          ],
                        ),
                      ),
                      if (card.brand != null)
                        Text(
                          card.brand!.toUpperCase(),
                          style: ts(14 * u, weight: FontWeight.w900, color: ink, letterSpacing: 0.4).copyWith(
                            fontStyle: card.brand!.toUpperCase() == 'VISA' ? FontStyle.italic : FontStyle.normal,
                          ),
                        ),
                    ],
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

/// Selo do banco no cartão: quadradinho branco com as iniciais na cor do banco.
class _BankSeal extends StatelessWidget {
  const _BankSeal({required this.bank, required this.size, required this.light});

  final BankInfo bank;
  final double size;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: light ? const Color(0xFF15120A) : Colors.white,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Text(
        bank.initials,
        style: ts(size * 0.42, weight: FontWeight.w900, color: bank.color, display: true),
      ),
    );
  }
}

class _ChipPainter extends CustomPainter {
  const _ChipPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.height * 0.22));
    canvas.drawRRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF6DE9A), Color(0xFFD4A94A), Color(0xFFF1D58A)],
        ).createShader(Offset.zero & size),
    );
    final line = Paint()
      ..color = const Color(0xFF9C7A2E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.height * 0.045;
    final w = size.width, h = size.height;
    canvas.drawLine(Offset(w * 0.33, 0), Offset(w * 0.33, h), line);
    canvas.drawLine(Offset(w * 0.67, 0), Offset(w * 0.67, h), line);
    canvas.drawLine(Offset(0, h * 0.5), Offset(w * 0.33, h * 0.5), line);
    canvas.drawLine(Offset(w * 0.67, h * 0.5), Offset(w, h * 0.5), line);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.33, h * 0.28, w * 0.34, h * 0.44), Radius.circular(h * 0.08)),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant _ChipPainter oldDelegate) => false;
}

/// Carrossel de cartões com o painel do cartão escolhido logo abaixo.
class CardsSection extends StatefulWidget {
  const CardsSection({super.key, required this.cards});

  final List<CardAccount> cards;

  @override
  State<CardsSection> createState() => _CardsSectionState();
}

class _CardsSectionState extends State<CardsSection> {
  PageController? _ctrl;
  double _fraction = 0;
  int _i = 0;

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cards = widget.cards;
    if (cards.isEmpty) return const SizedBox.shrink();
    if (_i >= cards.length) _i = 0;
    return LayoutBuilder(builder: (context, box) {
      final cardW = (box.maxWidth * 0.86).clamp(220.0, 360.0);
      final f = cards.length == 1 ? 1.0 : (cardW + 12) / box.maxWidth;
      if (_ctrl == null || (f - _fraction).abs() > 0.01) {
        _ctrl?.dispose();
        _fraction = f;
        _ctrl = PageController(viewportFraction: f, initialPage: _i);
      }
      final card = cards[_i];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: cardW / kCardRatio + 24,
            child: PageView.builder(
              controller: _ctrl,
              padEnds: cards.length == 1,
              itemCount: cards.length,
              onPageChanged: (i) => setState(() => _i = i),
              itemBuilder: (context, i) => Align(
                alignment: Alignment.topLeft,
                child: GestureDetector(
                  onTap: () => _ctrl!.animateToPage(i, duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
                  child: AnimatedScale(
                    scale: i == _i ? 1 : 0.94,
                    duration: const Duration(milliseconds: 220),
                    child: CardFace(card: cards[i], width: cardW, selected: i == _i),
                  ),
                ),
              ),
            ),
          ),
          if (cards.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < cards.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _i ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _i ? cards[i].bank.colorOn(C.palette.dark) : C.line,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                ],
              ),
            ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: CardDetails(key: ValueKey(card.id), card: card),
          ),
        ],
      );
    });
  }
}

/// O que importa no cartão escolhido: fatura, vencimento, limite e compras.
class CardDetails extends StatelessWidget {
  const CardDetails({super.key, required this.card});

  final CardAccount card;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final today = DateTime(state.now.year, state.now.month, state.now.day);
    final color = card.bank.colorOn(C.palette.dark);
    final bill = state.allBills.where((b) => !b.paid && b.kind == BillKind.cardInvoice && b.bankId == card.bankId).firstOrNull;
    final dueIn = card.dueDate == null ? null : DateTime(card.dueDate!.year, card.dueDate!.month, card.dueDate!.day).difference(today).inDays;
    final usedPct = (card.usedFraction * 100).round();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Fatura atual', style: ts(13, color: C.ink3)),
                    Text(state.money(card.invoiceCents), style: ts(24, weight: FontWeight.w800, display: true, tabular: true)),
                  ],
                ),
              ),
              if (bill != null) UrgencyPill(bill: bill, today: state.now),
            ],
          ),
          const SizedBox(height: Space.m),
          Row(
            children: [
              Expanded(
                child: _Fact(
                  icon: PhosphorIconsRegular.calendarCheck,
                  label: 'Vence',
                  value: card.dueDate == null ? '—' : shortDate(card.dueDate!),
                  hint: dueIn == null
                      ? null
                      : dueIn < 0
                          ? 'há ${-dueIn} dias'
                          : dueIn == 0
                              ? 'hoje'
                              : 'em $dueIn dias',
                ),
              ),
              Expanded(
                child: _Fact(
                  icon: PhosphorIconsRegular.lockSimple,
                  label: 'Fecha',
                  value: card.closeDate == null ? '—' : shortDate(card.closeDate!),
                  hint: 'melhor dia de compra: depois do fechamento',
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.m),
          Row(
            children: [
              Expanded(child: Text('Limite usado', style: ts(13, color: C.ink3))),
              Text('$usedPct%', style: ts(13, weight: FontWeight.w700, color: usedPct >= 80 ? C.erro : C.ink2)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: card.usedFraction.clamp(0.0, 1.0),
              minHeight: 8,
              color: usedPct >= 80 ? C.erro : color,
              backgroundColor: C.line,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Disponível ${state.money(card.availableCents)} de ${state.money(card.limitCents)}',
            style: ts(13, color: C.ink2, tabular: true),
          ),
          if (usedPct >= 80) ...[
            const SizedBox(height: Space.s),
            SupportNote('Seu limite está quase no fim. Segurar as próximas compras deixa a fatura mais leve.',
                icon: PhosphorIconsRegular.warningCircle),
          ],
          if (card.purchases.isNotEmpty) ...[
            const SizedBox(height: Space.m),
            Text('Compras recentes', style: ts(15, weight: FontWeight.w700)),
            for (final t in card.purchases.take(6))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14.5, weight: FontWeight.w600)),
                          Text('${t.category} · ${shortDate(t.date)}', style: ts(12.5, color: C.ink3)),
                        ],
                      ),
                    ),
                    if (t.installment != null)
                      Container(
                        margin: const EdgeInsets.only(right: Space.s),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(99), border: Border.all(color: C.line)),
                        child: Text(t.installment!, style: ts(11.5, weight: FontWeight.w700, color: C.ink2, tabular: true)),
                      ),
                    Text('−${state.money(t.amountCents)}', style: ts(14.5, weight: FontWeight.w700, tabular: true)),
                  ],
                ),
              ),
          ],
          if (bill != null) ...[
            const SizedBox(height: Space.s),
            OutlinedButton.icon(
              onPressed: () => showBillSheet(context, bill),
              icon: const Icon(PhosphorIconsRegular.receipt),
              label: const Text('Ver fatura e avisos'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value, this.hint});

  final IconData icon;
  final String label;
  final String value;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: C.ink3),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: ts(12.5, color: C.ink3)),
              Text(value, style: ts(15, weight: FontWeight.w700)),
              if (hint != null) Text(hint!, maxLines: 2, style: ts(11.5, color: C.ink3)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Escolher quais cartões aparecem no painel.
Future<void> showChooseCardsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => ListenableBuilder(
      listenable: AppScope.of(sheet),
      builder: (sheet, _) {
        final state = AppScope.of(sheet);
        final cards = state.allCards;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.l),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Cartões no painel', style: ts(21, weight: FontWeight.w800, display: true)),
                const SizedBox(height: 4),
                Text('Escolha quais cartões aparecem em Seus bancos.', style: ts(14, color: C.ink2)),
                const SizedBox(height: Space.m),
                for (final c in cards)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: !state.hiddenCardIds.contains(c.id),
                    onChanged: (v) => state.setCardShown(c.id, v),
                    secondary: Container(
                      width: 46,
                      height: 46 / kCardRatio,
                      decoration: BoxDecoration(color: c.bank.color, borderRadius: BorderRadius.circular(5)),
                    ),
                    title: Text(c.name, style: ts(15, weight: FontWeight.w600)),
                    subtitle: Text('final ${c.last4} · ${c.holderName}', style: ts(13, color: C.ink3)),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
