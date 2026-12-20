import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Símbolo do Incentiva BR: uma moeda com um broto de ipê saindo do topo,
/// desenhada como se fosse à mão. O dinheiro que você trava brota quando você
/// cumpre a etapa. As raias no alto são o "incentivo": um empurrãozinho para cima.
///
/// [LogoMark] mostra o desenho pronto. [HandDrawnLogo] anima o traço de 0 a 1.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Incentiva BR',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: HandDrawnLogoPainter(
            progress: 1,
            coin: C.mata,
            leaf: C.ipe,
            mark: C.onPrimary,
          ),
        ),
      ),
    );
  }
}

/// Logo animada: o traço é desenhado devagar, depois a cor "enche" o desenho.
class HandDrawnLogo extends StatelessWidget {
  const HandDrawnLogo({
    super.key,
    required this.progress,
    required this.size,
    required this.coin,
    required this.leaf,
    required this.mark,
  });

  /// De 0 (nada desenhado) a 1 (desenho completo).
  final double progress;
  final double size;
  final Color coin;
  final Color leaf;
  final Color mark;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: HandDrawnLogoPainter(progress: progress, coin: coin, leaf: leaf, mark: mark),
      ),
    );
  }
}

/// Um traço do desenho: o caminho, a janela de progresso em que ele é riscado
/// e o papel da cor.
class _Stroke {
  const _Stroke(this.path, this.from, this.to, this.role, this.width);

  final Path path;
  final double from;
  final double to;
  final _Role role;
  final double width;
}

enum _Role { coin, coinSketch, leaf, mark }

// Geometria no espaço unitário (0 a 1). Calculada uma vez.
final _Geometry _geo = _Geometry();

class _Geometry {
  _Geometry() {
    // Moeda: contorno com leve tremida de mão e um segundo traço por cima.
    final center = const Offset(0.5, 0.63);
    coinFill = _smooth(_wobblyCircle(center, 0.34, 56, -1.9, 1.0, 11, 0.012));
    coinFill.close();
    strokes.add(_Stroke(_smooth(_wobblyCircle(center, 0.34, 64, -1.9, 1.07, 3, 0.014)), 0.00, 0.42, _Role.coin, 0.040));
    strokes.add(_Stroke(_smooth(_wobblyCircle(center, 0.285, 48, -0.4, 0.62, 21, 0.016)), 0.30, 0.52, _Role.coinSketch, 0.020));

    // "i" dentro da moeda: ponto e haste, como se fosse de caneta marcadora.
    final dot = Path()
      ..moveTo(0.50, 0.505)
      ..quadraticBezierTo(0.503, 0.512, 0.499, 0.52);
    final stem = Path()
      ..moveTo(0.50, 0.595)
      ..quadraticBezierTo(0.497, 0.68, 0.502, 0.76);
    strokes.add(_Stroke(dot, 0.46, 0.52, _Role.mark, 0.070));
    strokes.add(_Stroke(stem, 0.50, 0.62, _Role.mark, 0.062));

    // Haste do broto.
    final sprout = Path()
      ..moveTo(0.50, 0.30)
      ..cubicTo(0.49, 0.24, 0.51, 0.19, 0.50, 0.12);
    strokes.add(_Stroke(sprout, 0.58, 0.74, _Role.coin, 0.044));

    // Duas folhas: contorno e depois preenchimento em amarelo-ipê.
    leafLeft = Path()
      ..moveTo(0.50, 0.205)
      ..cubicTo(0.40, 0.215, 0.27, 0.19, 0.21, 0.065)
      ..cubicTo(0.34, 0.045, 0.46, 0.095, 0.50, 0.205)
      ..close();
    leafRight = Path()
      ..moveTo(0.50, 0.165)
      ..cubicTo(0.60, 0.17, 0.75, 0.15, 0.81, 0.02)
      ..cubicTo(0.66, 0.0, 0.54, 0.05, 0.50, 0.165)
      ..close();
    strokes.add(_Stroke(leafLeft, 0.70, 0.84, _Role.leaf, 0.026));
    strokes.add(_Stroke(leafRight, 0.74, 0.88, _Role.leaf, 0.026));

    // Raias do incentivo: três tracinhos saindo para cima e para a direita.
    for (var i = 0; i < 3; i++) {
      final a = -0.9 + i * 0.42;
      final from = Offset(0.86 + math.cos(a) * 0.015, 0.34 + math.sin(a) * 0.015);
      final to = Offset(0.86 + math.cos(a) * 0.075, 0.34 + math.sin(a) * 0.075);
      final p = Path()
        ..moveTo(from.dx, from.dy)
        ..lineTo(to.dx, to.dy);
      strokes.add(_Stroke(p, 0.86 + i * 0.03, 0.92 + i * 0.03, _Role.leaf, 0.028));
    }
  }

  final List<_Stroke> strokes = [];
  late final Path coinFill;
  late final Path leafLeft;
  late final Path leafRight;
}

List<Offset> _wobblyCircle(Offset c, double r, int pts, double start, double turns, int seed, double jitter) {
  final rnd = math.Random(seed);
  final out = <Offset>[];
  var drift = 0.0;
  for (var i = 0; i <= pts; i++) {
    final a = start + 2 * math.pi * turns * i / pts;
    drift += (rnd.nextDouble() - 0.5) * jitter * 0.7;
    drift = drift.clamp(-jitter, jitter).toDouble();
    final rr = r * (1 + drift);
    out.add(Offset(c.dx + math.cos(a) * rr, c.dy + math.sin(a) * rr));
  }
  return out;
}

/// Liga os pontos com curvas suaves (pontos médios como destino).
Path _smooth(List<Offset> pts) {
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (var i = 1; i < pts.length - 1; i++) {
    final mid = Offset((pts[i].dx + pts[i + 1].dx) / 2, (pts[i].dy + pts[i + 1].dy) / 2);
    path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
  }
  path.lineTo(pts.last.dx, pts.last.dy);
  return path;
}

class HandDrawnLogoPainter extends CustomPainter {
  const HandDrawnLogoPainter({
    required this.progress,
    required this.coin,
    required this.leaf,
    required this.mark,
  });

  final double progress;
  final Color coin;
  final Color leaf;
  final Color mark;

  static double _window(double p, double a, double b) => ((p - a) / (b - a)).clamp(0.0, 1.0).toDouble();

  Color _color(_Role r) => switch (r) {
        _Role.coin => coin,
        _Role.coinSketch => mark.withValues(alpha: 0.45),
        _Role.leaf => leaf,
        _Role.mark => mark,
      };

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.scale(s, s);

    // Preenchimentos entram depois do traço, como quem pinta por dentro.
    final coinFillAlpha = _window(progress, 0.30, 0.52);
    if (coinFillAlpha > 0) {
      canvas.drawPath(_geo.coinFill, Paint()..color = coin.withValues(alpha: coinFillAlpha));
    }
    final leafFillAlpha = _window(progress, 0.80, 0.92);
    if (leafFillAlpha > 0) {
      final fill = Paint()..color = leaf.withValues(alpha: leafFillAlpha);
      canvas.drawPath(_geo.leafLeft, fill);
      canvas.drawPath(_geo.leafRight, fill);
    }

    for (final stroke in _geo.strokes) {
      final t = _window(progress, stroke.from, stroke.to);
      if (t <= 0) continue;
      final paint = Paint()
        ..color = _color(stroke.role)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = stroke.width;
      for (final metric in stroke.path.computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * t), paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant HandDrawnLogoPainter old) =>
      old.progress != progress || old.coin != coin || old.leaf != leaf || old.mark != mark;
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 22, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? C.ink;
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: 'Incentiva', style: ts(size, weight: FontWeight.w800, display: true, color: c)),
        TextSpan(
          text: ' BR',
          style: ts(size, weight: FontWeight.w500, display: true, color: c.withValues(alpha: 0.7)),
        ),
      ]),
    );
  }
}
