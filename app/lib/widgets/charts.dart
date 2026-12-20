import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Gráficos simples e animados, desenhados no próprio app (sem dependências).
/// Cada um entra com uma animação curta e respeita "reduzir movimento".

Duration _anim(BuildContext context, [int ms = 900]) =>
    MediaQuery.of(context).disableAnimations ? Duration.zero : Duration(milliseconds: ms);

/// Uma fatia da rosca.
class DonutSlice {
  const DonutSlice({required this.label, required this.value, required this.color, this.icon});

  final String label;
  final int value;
  final Color color;
  final IconData? icon;
}

/// Gráfico de rosca com o total no meio.
class DonutChart extends StatelessWidget {
  const DonutChart({super.key, required this.slices, required this.centerTop, required this.centerBottom, this.size = 180});

  final List<DonutSlice> slices;
  final String centerTop;
  final String centerBottom;
  final double size;

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<int>(0, (s, e) => s + e.value);
    return Semantics(
      label: 'Gráfico de rosca. ${slices.map((s) => '${s.label} ${(total == 0 ? 0 : s.value * 100 / total).round()} por cento').join(', ')}',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: _anim(context),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: _DonutPainter(slices: slices, t: t, track: C.line),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(centerTop, style: ts(18, weight: FontWeight.w800, display: true, tabular: true)),
                  Text(centerBottom, style: ts(12.5, color: C.ink3)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.slices, required this.t, required this.track});

  final List<DonutSlice> slices;
  final double t;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.13;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.shortestSide / 2 - stroke / 2);
    canvas.drawArc(rect, 0, math.pi * 2, false, Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke);
    final total = slices.fold<int>(0, (s, e) => s + e.value);
    if (total == 0) return;
    var start = -math.pi / 2;
    const gap = 0.025;
    for (final s in slices) {
      final sweep = (s.value / total) * math.pi * 2 * t;
      if (sweep > gap) {
        canvas.drawArc(rect, start + gap / 2, sweep - gap, false, Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt);
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.t != t || old.slices != slices || old.track != track;
}

/// Barras verticais com rótulo embaixo e valor em cima.
class BarChart extends StatelessWidget {
  const BarChart({
    super.key,
    required this.values,
    required this.labels,
    this.valueLabel,
    this.highlightLast = true,
    this.height = 150,
    this.color,
  });

  final List<int> values;
  final List<String> labels;
  final String Function(int value)? valueLabel;
  final bool highlightLast;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final maxV = values.isEmpty ? 1 : math.max(1, values.reduce(math.max));
    final base = color ?? C.mata;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: _anim(context),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < values.length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (valueLabel != null)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            valueLabel!(values[i]),
                            style: ts(11, weight: FontWeight.w700, tabular: true, color: C.ink2),
                          ),
                        ),
                      const SizedBox(height: 4),
                      Container(
                        height: math.max(3.0, (height - 44) * (values[i] / maxV) * t),
                        decoration: BoxDecoration(
                          color: highlightLast && i == values.length - 1 ? base : base.withValues(alpha: 0.38),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(labels[i], style: ts(11.5, color: C.ink3), maxLines: 1),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Linha com área preenchida. Opcionalmente uma segunda linha (ex.: "só o que você guardou").
class AreaLineChart extends StatelessWidget {
  const AreaLineChart({
    super.key,
    required this.values,
    this.secondary,
    this.height = 160,
    this.color,
    this.secondaryColor,
  });

  final List<int> values;
  final List<int>? secondary;
  final double height;
  final Color? color;
  final Color? secondaryColor;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: _anim(context, 1100),
      curve: Curves.easeInOutCubic,
      builder: (context, t, _) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _AreaPainter(
            values: values,
            secondary: secondary,
            t: t,
            color: color ?? C.mata,
            secondaryColor: secondaryColor ?? C.ink3,
            grid: C.line,
          ),
        ),
      ),
    );
  }
}

class _AreaPainter extends CustomPainter {
  _AreaPainter({
    required this.values,
    required this.secondary,
    required this.t,
    required this.color,
    required this.secondaryColor,
    required this.grid,
  });

  final List<int> values;
  final List<int>? secondary;
  final double t;
  final Color color;
  final Color secondaryColor;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final all = [...values, ...?secondary];
    final maxV = math.max(1, all.reduce(math.max)).toDouble();
    const pad = 6.0;
    final h = size.height - pad * 2;
    for (var i = 0; i <= 3; i++) {
      final y = pad + h * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), Paint()
        ..color = grid
        ..strokeWidth = 1);
    }
    Offset pt(List<int> v, int i) =>
        Offset(size.width * i / (v.length - 1), pad + h - h * (v[i] / maxV));

    final visible = (values.length - 1) * t;
    Path line(List<int> v) {
      final p = Path()..moveTo(pt(v, 0).dx, pt(v, 0).dy);
      for (var i = 1; i < v.length; i++) {
        if (i > visible + 1) break;
        final a = pt(v, i - 1);
        var b = pt(v, i);
        if (i > visible) b = Offset.lerp(a, b, visible - (i - 1))!;
        // Com muitos pontos, retas já ficam suaves; curvas por segmento criariam ondas.
        if (v.length > 12) {
          p.lineTo(b.dx, b.dy);
        } else {
          final mid = (a.dx + b.dx) / 2;
          p.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
        }
      }
      return p;
    }

    if (secondary != null && secondary!.length == values.length) {
      canvas.drawPath(line(secondary!), Paint()
        ..color = secondaryColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round);
    }

    final main = line(values);
    final metrics = main.computeMetrics().toList();
    final endX = metrics.isEmpty ? 0.0 : (metrics.last.getTangentForOffset(metrics.last.length)?.position.dx ?? 0);
    final area = Path.from(main)
      ..lineTo(endX, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.32), color.withValues(alpha: 0.0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(main, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round);
    if (metrics.isNotEmpty) {
      final end = metrics.last.getTangentForOffset(metrics.last.length)?.position;
      if (end != null) {
        canvas.drawCircle(end, 6, Paint()..color = color);
        canvas.drawCircle(end, 3, Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AreaPainter old) => old.t != t || old.values != values || old.color != color;
}

/// Número que sobe até o valor final (ex.: saldo). [format] recebe centavos.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.cents, required this.format, required this.style});

  final int cents;
  final String Function(int) format;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: cents.toDouble()),
      duration: _anim(context, 1000),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(format(v.round()), style: style),
    );
  }
}
