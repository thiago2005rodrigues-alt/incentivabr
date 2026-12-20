import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Símbolo: uma moeda verde-mata com um broto de ipê saindo do topo.
/// O dinheiro que você trava brota quando você cumpre a etapa.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Incentiva BR',
      image: true,
      child: SizedBox.square(dimension: size, child: CustomPaint(painter: _LogoPainter())),
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final coinCenter = Offset(w * 0.5, w * 0.62);
    final r = w * 0.36;
    canvas.drawCircle(coinCenter, r, Paint()..color = C.mata);
    canvas.drawCircle(
      coinCenter,
      r * 0.72,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.04,
    );

    // Haste do broto.
    final stem = Paint()
      ..color = C.mata
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.07;
    canvas.drawLine(Offset(w * 0.5, w * 0.3), Offset(w * 0.5, w * 0.12), stem);

    // Duas folhas em amarelo-ipê.
    final leaf = Paint()..color = C.ipe;
    final left = Path()
      ..moveTo(w * 0.5, w * 0.2)
      ..quadraticBezierTo(w * 0.22, w * 0.18, w * 0.2, w * 0.02)
      ..quadraticBezierTo(w * 0.42, w * 0.02, w * 0.5, w * 0.2)
      ..close();
    final right = Path()
      ..moveTo(w * 0.5, w * 0.16)
      ..quadraticBezierTo(w * 0.78, w * 0.16, w * 0.82, w * 0.0)
      ..quadraticBezierTo(w * 0.58, w * 0.0, w * 0.5, w * 0.16)
      ..close();
    canvas.drawPath(left, leaf);
    canvas.drawPath(right, leaf);

    // "i" dentro da moeda.
    final ink = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(w * 0.5, w * 0.5), w * 0.045, ink);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.5, w * 0.7), width: w * 0.09, height: w * 0.24),
        Radius.circular(w * 0.04),
      ),
      ink,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 22, this.color = C.ink});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: 'Incentiva', style: ts(size, weight: FontWeight.w800, display: true, color: color)),
        TextSpan(
          text: ' BR',
          style: ts(size, weight: FontWeight.w500, display: true, color: color.withValues(alpha: 0.7)),
        ),
      ]),
    );
  }
}
