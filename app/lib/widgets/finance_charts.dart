import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/open_finance.dart';
import '../domain/money.dart';
import '../theme/tokens.dart';

const _months = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

String _dayLabel(DateTime d) => '${d.day} ${_months[d.month - 1]}';

/// Valor curto para eixos: R$ 1,2 mil, R$ 850.
String axisMoney(int cents) {
  final r = cents / 100;
  if (r.abs() >= 1000000) return 'R\$ ${(r / 1000000).toStringAsFixed(1).replaceAll('.', ',')} mi';
  if (r.abs() >= 1000) return 'R\$ ${(r / 1000).toStringAsFixed(1).replaceAll('.', ',')} mil';
  return 'R\$ ${r.round()}';
}

/// Uma linha do gráfico principal (um banco).
class LineSeries {
  const LineSeries({required this.label, required this.color, required this.values});

  final String label;
  final Color color;

  /// Um valor por dia, alinhado com as datas do gráfico.
  final List<int> values;
}

/// Gráfico de linhas com vários bancos. Arraste o dedo para ver o valor de
/// cada banco no dia (linha de mira e caixa com os valores).
class MultiLineChart extends StatefulWidget {
  const MultiLineChart({
    super.key,
    required this.series,
    required this.dates,
    this.height = 230,
    this.hideValues = false,
  });

  final List<LineSeries> series;
  final List<DateTime> dates;
  final double height;
  final bool hideValues;

  @override
  State<MultiLineChart> createState() => _MultiLineChartState();
}

class _MultiLineChartState extends State<MultiLineChart> {
  int? _cursor;

  void _set(Offset local, double width) {
    final n = widget.dates.length;
    if (n < 2) return;
    final plotW = width - _MultiLinePainter.leftPad;
    final i = (((local.dx - _MultiLinePainter.leftPad) / plotW) * (n - 1)).round().clamp(0, n - 1);
    if (i != _cursor) setState(() => _cursor = i);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return LayoutBuilder(builder: (context, box) {
      return Semantics(
        label: 'Gráfico de saldo por banco: ${widget.series.map((s) => s.label).join(', ')}',
        child: GestureDetector(
          onHorizontalDragStart: (d) => _set(d.localPosition, box.maxWidth),
          onHorizontalDragUpdate: (d) => _set(d.localPosition, box.maxWidth),
          onHorizontalDragEnd: (_) => setState(() => _cursor = null),
          onTapDown: (d) => _set(d.localPosition, box.maxWidth),
          onTapUp: (_) => Future<void>.delayed(const Duration(seconds: 2), () {
            if (mounted) setState(() => _cursor = null);
          }),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: reduce ? Duration.zero : const Duration(milliseconds: 1000),
            curve: Curves.easeInOutCubic,
            builder: (context, t, _) => SizedBox(
              height: widget.height,
              width: double.infinity,
              child: CustomPaint(
                painter: _MultiLinePainter(
                  series: widget.series,
                  dates: widget.dates,
                  t: t,
                  cursor: _cursor,
                  grid: C.line,
                  ink: C.ink,
                  ink3: C.ink3,
                  surface: C.surface,
                  hideValues: widget.hideValues,
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _MultiLinePainter extends CustomPainter {
  _MultiLinePainter({
    required this.series,
    required this.dates,
    required this.t,
    required this.cursor,
    required this.grid,
    required this.ink,
    required this.ink3,
    required this.surface,
    required this.hideValues,
  });

  static const leftPad = 56.0;
  static const bottomPad = 22.0;

  final List<LineSeries> series;
  final List<DateTime> dates;
  final double t;
  final int? cursor;
  final Color grid, ink, ink3, surface;
  final bool hideValues;

  void _text(Canvas c, String s, Offset at, Color color, {double size = 10.5, bool right = false, FontWeight w = FontWeight.w500}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color, fontWeight: w, fontFamily: F.text)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, right ? at - Offset(tp.width, 0) : at);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = dates.length;
    if (n < 2 || series.isEmpty) return;
    final all = series.expand((s) => s.values);
    var maxV = all.reduce(math.max).toDouble();
    var minV = math.min(0, all.reduce(math.min)).toDouble();
    if (maxV == minV) maxV = minV + 1;
    maxV *= 1.08;
    final plot = Rect.fromLTWH(leftPad, 6, size.width - leftPad, size.height - bottomPad - 6);
    double y(int v) => plot.bottom - (v - minV) / (maxV - minV) * plot.height;
    double x(int i) => plot.left + plot.width * i / (n - 1);

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var k = 0; k <= 3; k++) {
      final v = minV + (maxV - minV) * k / 3;
      final yy = plot.bottom - plot.height * k / 3;
      canvas.drawLine(Offset(plot.left, yy), Offset(plot.right, yy), gridPaint);
      _text(canvas, hideValues ? '••••' : axisMoney(v.round()), Offset(leftPad - 6, yy - 7), ink3, right: true);
    }
    for (final i in [0, (n - 1) ~/ 2, n - 1]) {
      final label = _dayLabel(dates[i]);
      final tp = TextPainter(
        text: TextSpan(text: label, style: TextStyle(fontSize: 10.5, color: ink3, fontFamily: F.text)),
        textDirection: TextDirection.ltr,
      )..layout();
      final dx = (x(i) - tp.width / 2).clamp(plot.left, plot.right - tp.width);
      tp.paint(canvas, Offset(dx, plot.bottom + 6));
    }

    final visible = (n - 1) * t;
    for (final s in series) {
      final path = Path()..moveTo(x(0), y(s.values[0]));
      for (var i = 1; i < n; i++) {
        if (i > visible + 1) break;
        var p = Offset(x(i), y(s.values[i]));
        if (i > visible) p = Offset.lerp(Offset(x(i - 1), y(s.values[i - 1])), p, visible - (i - 1))!;
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
      if (t >= 1) {
        final end = Offset(x(n - 1), y(s.values.last));
        canvas.drawCircle(end, 4.5, Paint()..color = s.color);
        canvas.drawCircle(end, 2, Paint()..color = surface);
      }
    }

    // Mira e caixa de valores.
    final c = cursor;
    if (c != null && t >= 1) {
      final cx = x(c);
      canvas.drawLine(Offset(cx, plot.top), Offset(cx, plot.bottom), Paint()
        ..color = ink.withValues(alpha: 0.35)
        ..strokeWidth = 1);
      final rows = [...series]..sort((a, b) => b.values[c].compareTo(a.values[c]));
      for (final s in series) {
        canvas.drawCircle(Offset(cx, y(s.values[c])), 4, Paint()..color = s.color);
      }
      const rowH = 16.0;
      final boxW = 168.0;
      final boxH = 24 + rows.length * rowH;
      final bx = cx + 10 + boxW > plot.right ? cx - 10 - boxW : cx + 10;
      final box = RRect.fromRectAndRadius(Rect.fromLTWH(bx, plot.top + 4, boxW, boxH), const Radius.circular(10));
      canvas.drawRRect(box.shift(const Offset(0, 2)), Paint()..color = const Color(0x33000000));
      canvas.drawRRect(box, Paint()..color = surface);
      _text(canvas, _dayLabel(dates[c]), Offset(bx + 10, plot.top + 9), ink3, size: 11, w: FontWeight.w700);
      for (var r = 0; r < rows.length; r++) {
        final ry = plot.top + 26 + r * rowH;
        canvas.drawCircle(Offset(bx + 14, ry + 6), 4, Paint()..color = rows[r].color);
        _text(canvas, rows[r].label, Offset(bx + 24, ry), ink, size: 11);
        _text(canvas, hideValues ? '••••' : formatBRL(rows[r].values[c]), Offset(bx + boxW - 10, ry), ink,
            size: 11, right: true, w: FontWeight.w700);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MultiLinePainter old) =>
      old.t != t || old.cursor != cursor || old.series != series || old.hideValues != hideValues || old.grid != grid;
}

/// Gráfico de velas do saldo diário de um banco, na cor do banco:
/// vela cheia = o saldo subiu no dia; vela vazada = desceu.
class CandleChart extends StatefulWidget {
  const CandleChart({super.key, required this.candles, required this.color, this.height = 220, this.hideValues = false});

  final List<DayCandle> candles;
  final Color color;
  final double height;
  final bool hideValues;

  @override
  State<CandleChart> createState() => _CandleChartState();
}

class _CandleChartState extends State<CandleChart> {
  int? _cursor;

  void _set(Offset p, double w) {
    final n = widget.candles.length;
    if (n == 0) return;
    final i = (((p.dx - _CandlePainter.leftPad) / (w - _CandlePainter.leftPad)) * n).floor().clamp(0, n - 1);
    if (i != _cursor) setState(() => _cursor = i);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return LayoutBuilder(
      builder: (context, box) => GestureDetector(
        onHorizontalDragStart: (d) => _set(d.localPosition, box.maxWidth),
        onHorizontalDragUpdate: (d) => _set(d.localPosition, box.maxWidth),
        onHorizontalDragEnd: (_) => setState(() => _cursor = null),
        onTapDown: (d) => _set(d.localPosition, box.maxWidth),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: reduce ? Duration.zero : const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) => SizedBox(
            height: widget.height,
            width: double.infinity,
            child: CustomPaint(
              painter: _CandlePainter(
                candles: widget.candles,
                color: widget.color,
                t: t,
                cursor: _cursor,
                grid: C.line,
                ink: C.ink,
                ink3: C.ink3,
                surface: C.surface,
                hideValues: widget.hideValues,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CandlePainter extends CustomPainter {
  _CandlePainter({
    required this.candles,
    required this.color,
    required this.t,
    required this.cursor,
    required this.grid,
    required this.ink,
    required this.ink3,
    required this.surface,
    required this.hideValues,
  });

  static const leftPad = 56.0;

  final List<DayCandle> candles;
  final Color color;
  final double t;
  final int? cursor;
  final Color grid, ink, ink3, surface;
  final bool hideValues;

  @override
  void paint(Canvas canvas, Size size) {
    final n = candles.length;
    if (n == 0) return;
    var hi = candles.map((c) => c.high).reduce(math.max).toDouble();
    var lo = candles.map((c) => c.low).reduce(math.min).toDouble();
    final pad = (hi - lo) * 0.08 + 1;
    hi += pad;
    lo -= pad;
    final plot = Rect.fromLTWH(leftPad, 6, size.width - leftPad, size.height - 28);
    double y(num v) => plot.bottom - (v - lo) / (hi - lo) * plot.height;
    final slot = plot.width / n;
    final body = math.max(1.5, slot * 0.62);

    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var k = 0; k <= 3; k++) {
      final v = lo + (hi - lo) * k / 3;
      final yy = plot.bottom - plot.height * k / 3;
      canvas.drawLine(Offset(plot.left, yy), Offset(plot.right, yy), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: hideValues ? '••••' : axisMoney(v.round()),
          style: TextStyle(fontSize: 10.5, color: ink3, fontFamily: F.text),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - 6 - tp.width, yy - 7));
    }
    for (final i in [0, (n - 1) ~/ 2, n - 1]) {
      final tp = TextPainter(
        text: TextSpan(text: _dayLabel(candles[i].day), style: TextStyle(fontSize: 10.5, color: ink3, fontFamily: F.text)),
        textDirection: TextDirection.ltr,
      )..layout();
      final cx = plot.left + slot * (i + 0.5);
      tp.paint(canvas, Offset((cx - tp.width / 2).clamp(plot.left, plot.right - tp.width), plot.bottom + 8));
    }

    final shown = (n * t).ceil();
    for (var i = 0; i < shown; i++) {
      final c = candles[i];
      final cx = plot.left + slot * (i + 0.5);
      final wick = Paint()
        ..color = c.up ? color : color.withValues(alpha: 0.75)
        ..strokeWidth = math.max(1, body * 0.16);
      canvas.drawLine(Offset(cx, y(c.high)), Offset(cx, y(c.low)), wick);
      final top = y(math.max(c.open, c.close));
      final bottom = y(math.min(c.open, c.close));
      final rect = Rect.fromLTRB(cx - body / 2, top, cx + body / 2, math.max(bottom, top + 1.5));
      if (c.up) {
        canvas.drawRect(rect, Paint()..color = color);
      } else {
        canvas.drawRect(rect, Paint()..color = surface);
        canvas.drawRect(rect, Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, body * 0.14));
      }
    }

    final ci = cursor;
    if (ci != null && t >= 1) {
      final c = candles[ci];
      final cx = plot.left + slot * (ci + 0.5);
      canvas.drawLine(Offset(cx, plot.top), Offset(cx, plot.bottom), Paint()
        ..color = ink.withValues(alpha: 0.35)
        ..strokeWidth = 1);
      final change = c.close - c.open;
      final lines = [
        _dayLabel(c.day),
        'Fechou ${hideValues ? '••••' : formatBRL(c.close)}',
        '${change >= 0 ? '+' : '−'}${hideValues ? '••••' : formatBRL(change.abs())} no dia',
      ];
      const boxW = 150.0, boxH = 58.0;
      final bx = cx + 10 + boxW > plot.right ? cx - 10 - boxW : cx + 10;
      final box = RRect.fromRectAndRadius(Rect.fromLTWH(bx, plot.top + 4, boxW, boxH), const Radius.circular(10));
      canvas.drawRRect(box.shift(const Offset(0, 2)), Paint()..color = const Color(0x33000000));
      canvas.drawRRect(box, Paint()..color = surface);
      for (var r = 0; r < lines.length; r++) {
        final tp = TextPainter(
          text: TextSpan(
            text: lines[r],
            style: TextStyle(
              fontSize: 11,
              color: r == 0 ? ink3 : ink,
              fontWeight: r == 0 ? FontWeight.w700 : FontWeight.w600,
              fontFamily: F.text,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: boxW - 20);
        tp.paint(canvas, Offset(bx + 10, plot.top + 9 + r * 16));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CandlePainter old) =>
      old.t != t || old.cursor != cursor || old.candles != candles || old.color != color || old.hideValues != hideValues;
}
