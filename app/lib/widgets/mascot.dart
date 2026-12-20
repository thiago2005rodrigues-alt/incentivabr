import 'dart:math' as math;

import 'package:flutter/material.dart';

part 'mascot_data.dart';

/// Humor do Juba, o leão mascote do Incentiva BR.
enum MascotMood {
  /// Olhar firme e sorriso: o padrão.
  happy,

  /// Acenando de boca aberta: boas-vindas e conquistas.
  cheer,

  /// Olhos fechados, sereno: respiração e momentos difíceis.
  calm,

  /// Sorriso de olhos fechados: orgulho do que a pessoa fez.
  proud,
}

/// O mascote Juba. Forte e protetor: anda junto, nunca dá bronca.
/// O desenho vem de `tools/mascot/juba.py` (mesma fonte dos arquivos da marca).
class Mascot extends StatefulWidget {
  const Mascot({super.key, this.mood = MascotMood.happy, this.size = 120, this.alive = true, this.label});

  final MascotMood mood;
  final double size;

  /// Respira de leve (sobe e desce). Desliga sozinho com "reduzir movimento".
  final bool alive;
  final String? label;

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = widget.alive && !MediaQuery.of(context).disableAnimations;
    // Poucos ciclos e para: não deixa animação infinita rodando no fundo.
    if (animate && !_c.isAnimating && _c.value == 0) {
      _c.forward().then((_) {
        if (mounted) _c.reverse();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  List<_Sh> get _shapes => switch (widget.mood) {
        MascotMood.happy => _happy,
        MascotMood.cheer => _cheer,
        MascotMood.calm => _calm,
        MascotMood.proud => _proud,
      };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: widget.label ?? 'Juba, o leão do Incentiva BR',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.85, end: 1),
        duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 700),
        curve: Curves.elasticOut,
        builder: (context, pop, child) => Transform.scale(scale: pop, child: child),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(_c.value);
            return Transform.translate(
              offset: Offset(0, -widget.size * 0.025 * math.sin(t * math.pi)),
              child: SizedBox.square(
                dimension: widget.size,
                child: CustomPaint(painter: _MascotPainter(_shapes)),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Uma forma do desenho: elipse ([e]) ou caminho ([p]) no espaço 0..1.
class _Sh {
  const _Sh.e(this.cx, this.cy, this.rx, this.ry, {this.fill, this.stroke, this.sw = 0.014, this.alpha = 1})
      : ellipse = true,
        values = const [];

  const _Sh.p(this.values, {this.fill, this.stroke, this.sw = 0.014})
      : ellipse = false,
        alpha = 1,
        cx = 0,
        cy = 0,
        rx = 0,
        ry = 0;

  final bool ellipse;
  final List<double> values;
  final double cx, cy, rx, ry;
  final Color? fill;
  final Color? stroke;
  final double sw;
  final double alpha;

  /// Caminho: 0 = mover, 1 = linha, 2 = cúbica, 3 = quadrática, 4 = fechar.
  Path path(double s) {
    final p = Path();
    if (ellipse) {
      p.addOval(Rect.fromCenter(center: Offset(cx * s, cy * s), width: rx * 2 * s, height: ry * 2 * s));
      return p;
    }
    var i = 0;
    while (i < values.length) {
      final op = values[i++].toInt();
      switch (op) {
        case 0:
          p.moveTo(values[i] * s, values[i + 1] * s);
          i += 2;
        case 1:
          p.lineTo(values[i] * s, values[i + 1] * s);
          i += 2;
        case 2:
          p.cubicTo(values[i] * s, values[i + 1] * s, values[i + 2] * s, values[i + 3] * s, values[i + 4] * s, values[i + 5] * s);
          i += 6;
        case 3:
          p.quadraticBezierTo(values[i] * s, values[i + 1] * s, values[i + 2] * s, values[i + 3] * s);
          i += 4;
        default:
          p.close();
      }
    }
    return p;
  }
}

/// Símbolo da marca: a cabeça do Juba num círculo verde (mesmo desenho do
/// favicon). Com [progress] < 1, as formas aparecem uma a uma (abertura).
class LionMark extends StatelessWidget {
  const LionMark({super.key, this.size = 40, this.progress = 1});

  final double size;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Incentiva BR',
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _MascotPainter(_symbol, progress: progress)),
      ),
    );
  }
}

class _MascotPainter extends CustomPainter {
  const _MascotPainter(this.shapes, {this.progress = 1});

  final List<_Sh> shapes;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final n = shapes.length;
    for (var i = 0; i < n; i++) {
      final sh = shapes[i];
      final a = progress >= 1 ? 1.0 : (progress * (n + 2) - i).clamp(0.0, 1.0);
      if (a <= 0) continue;
      final path = sh.path(s);
      if (a < 1) {
        canvas.save();
        final c = path.getBounds().center;
        final k = 0.6 + 0.4 * Curves.easeOutBack.transform(a);
        canvas.translate(c.dx, c.dy);
        canvas.scale(k);
        canvas.translate(-c.dx, -c.dy);
      }
      if (sh.fill != null) {
        canvas.drawPath(path, Paint()..color = sh.fill!.withValues(alpha: sh.alpha * a));
      }
      if (sh.stroke != null) {
        canvas.drawPath(
          path,
          Paint()
            ..color = sh.stroke!.withValues(alpha: sh.alpha * a)
            ..style = PaintingStyle.stroke
            ..strokeWidth = sh.sw * s
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
      if (a < 1) canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _MascotPainter old) => !identical(old.shapes, shapes) || old.progress != progress;
}
