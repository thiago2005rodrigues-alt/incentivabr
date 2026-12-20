import 'package:flutter/material.dart';
import '../theme/phosphor.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../domain/money.dart';
import '../theme/theme.dart';
import '../theme/tokens.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.l),
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final plain = color == null || color == C.surface;
    final dark = C.palette.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        border: plain ? Border.all(color: C.line.withValues(alpha: dark ? 1 : 0.7), width: 1) : null,
        boxShadow: plain && !dark
            ? const [
                BoxShadow(color: Color(0x0F0B2A1F), blurRadius: 18, offset: Offset(0, 6)),
                BoxShadow(color: Color(0x0A0B2A1F), blurRadius: 3, offset: Offset(0, 1)),
              ]
            : null,
      ),
      child: Material(
        color: color ?? C.surface,
        borderRadius: BorderRadius.circular(Radii.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.xs, Space.xl, 0, Space.s),
      child: Row(
        children: [
          Expanded(child: Text(title, style: ts(18, weight: FontWeight.w700, display: true, letterSpacing: -0.2))),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}

/// Selo de categoria: ícone + nome (cor nunca é o único sinal).
class CategoryBadge extends StatelessWidget {
  const CategoryBadge(this.category, {super.key, this.compact = false});

  final MissionCategory category;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(color: category.soft, borderRadius: BorderRadius.circular(14)),
        child: Icon(category.icon, color: category.color, size: 24, semanticLabel: category.label),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: category.soft, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: 16, color: category.color),
          const SizedBox(width: 6),
          Text(category.label, style: ts(13, weight: FontWeight.w700, color: category.color)),
        ],
      ),
    );
  }
}

/// Barra de duas camadas: liberado (ipê) sobre o travado (azul-cofre claro).
class MissionProgressBar extends StatelessWidget {
  const MissionProgressBar({super.key, required this.progress, this.height = 10});

  final double progress;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    return Semantics(
      label: 'Progresso da missão',
      value: '${(p * 100).round()} por cento liberado',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: C.cofreSoft)),
              FractionallySizedBox(
                widthFactor: p == 0 ? 0.0 : (p < 0.03 ? 0.03 : p),
                child: Container(
                  decoration: BoxDecoration(
                    color: C.ipe,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MissionCard extends StatelessWidget {
  const MissionCard({super.key, required this.mission, this.onTap});

  final Mission mission;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final m = mission;
    final tt = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryBadge(m.category, compact: true),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.title, style: tt.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      m.finished || m.closed
                          ? 'Concluída · ${m.stagesDone} etapas'
                          : '${m.stagesDone} etapas · faltam ${m.stagesLeft}',
                      style: tt.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(PhosphorIconsRegular.caretRight, color: C.ink3),
            ],
          ),
          const SizedBox(height: Space.l),
          MissionProgressBar(progress: m.progress),
          const SizedBox(height: Space.s),
          Row(
            children: [
              Icon(PhosphorIconsRegular.plant, size: 16, color: C.bolso),
              const SizedBox(width: 4),
              Text(
                state.money(m.releasedCents),
                style: ts(14, weight: FontWeight.w700, tabular: true),
              ),
              Expanded(
                child: Text(' liberados', style: tt.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              Icon(PhosphorIconsRegular.lockSimple, size: 15, color: C.cofre),
              const SizedBox(width: 4),
              Text(
                'de ${state.hideValues ? '••••' : formatBRLShort(m.lockedCents)}',
                style: ts(14, weight: FontWeight.w600, color: C.cofre, tabular: true),
              ),
            ],
          ),
          if (!m.finished && !m.closed) ...[
            const SizedBox(height: Space.m),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(12)),
              child: Text.rich(
                TextSpan(
                  style: ts(14, color: C.ink2),
                  children: [
                    const TextSpan(text: 'Próxima etapa libera '),
                    TextSpan(
                      text: formatBRL(m.nextReleaseCents),
                      style: ts(14, weight: FontWeight.w700, tabular: true),
                    ),
                    if (m.streak > 0)
                      TextSpan(text: ' · sequência de ${m.streak}', style: ts(14, color: C.mata, weight: FontWeight.w600)),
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

class TxTile extends StatelessWidget {
  const TxTile(this.tx, {super.key});

  final Transaction tx;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final positive = tx.amountCents > 0;
    final isMission = tx.kind == TxKind.missionLock ||
        tx.kind == TxKind.missionRelease ||
        tx.kind == TxKind.missionWithdraw ||
        tx.kind == TxKind.missionRefund;
    final isInvest = tx.kind == TxKind.invest || tx.kind == TxKind.redeem;
    final bg = isMission
        ? (tx.kind == TxKind.missionLock ? C.cofreSoft : C.ipeSoft)
        : isInvest
            ? C.mataSoft
            : C.bg;
    final fg = isMission
        ? (tx.kind == TxKind.missionLock ? C.cofre : C.bolso)
        : isInvest
            ? C.mata
            : C.ink2;
    final icon = tx.reason?.icon ?? tx.icon;
    final amount = state.hideValues ? 'R\$ ••••' : formatBRL(tx.amountCents, showPlus: true);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, size: 20, color: fg),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tx.title, style: ts(15, weight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text('${tx.subtitle} · ${formatDay(tx.date)} ${formatTime(tx.date)}',
                    style: ts(13, color: C.ink3), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: Space.s),
          Text(
            amount,
            style: ts(15, weight: FontWeight.w700, tabular: true, color: positive ? C.mata : C.ink),
          ),
        ],
      ),
    );
  }
}

/// Envolve o conteúdo numa coluna de largura máxima (fica bom no desktop/web).
class Constrained extends StatelessWidget {
  const Constrained({super.key, required this.child, this.maxWidth = 560});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Entrada suave: o conteúdo aparece subindo um pouco. [delay] escalona itens de
/// uma lista. Não usa timers, então é seguro nos testes. Respeita "reduzir movimento".
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 420),
    this.dy = 14,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double dy;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.delay + widget.duration,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Interval(
      widget.delay.inMilliseconds / (widget.delay + widget.duration).inMilliseconds,
      1.0,
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    // FadeTransition + SlideTransition não reconstroem o filho a cada quadro e,
    // no fim (opacidade 1), deixam de criar camada.
    return FadeTransition(
      opacity: _t,
      child: AnimatedBuilder(
        animation: _t,
        child: widget.child,
        builder: (context, child) => Transform.translate(offset: Offset(0, (1 - _t.value) * widget.dy), child: child),
      ),
    );
  }
}

/// Mensagem de apoio: ícone, frase curta e acolhedora. Usada em corrida, hábitos,
/// gastos e investimentos. Nunca culpa; só reconhece o esforço.
class SupportNote extends StatelessWidget {
  const SupportNote(this.message, {super.key, this.icon = PhosphorIconsRegular.heart, this.color});

  final String message;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? C.mataSoft;
    final iconColor = color == null ? C.mata : C.on(bg);
    final textColor = color == null ? C.ink : C.on(bg);
    return Container(
      padding: const EdgeInsets.all(Space.l),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(Radii.card)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: Space.m),
          Expanded(
            child: Text(message, style: ts(15, weight: FontWeight.w600, color: textColor, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
